import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pharmacy/constants/app_constants.dart';
import 'package:pharmacy/models/app_user.dart';
import 'package:pharmacy/models/audit_log.dart';
import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/models/requested_medicine.dart';
import 'package:pharmacy/models/sold_medicine.dart';

class MedicinesSnapshot {
  const MedicinesSnapshot({required this.items, this.isFromCache = false});

  final List<Medicine> items;
  final bool isFromCache;
}

class PharmacyService {
  PharmacyService({FirebaseFirestore? database}) : _firestore = database;

  static final PharmacyService instance = PharmacyService();

  final FirebaseFirestore? _firestore;

  /// Resolved lazily so demo/test entry points can construct the service
  /// without initializing Firebase.
  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _medicines =>
      _db.collection(AppConstants.medicinesCollection);

  CollectionReference<Map<String, dynamic>> get _sold =>
      _db.collection(AppConstants.soldCollection);

  CollectionReference<Map<String, dynamic>> get _requested =>
      _db.collection(AppConstants.requestedCollection);

  CollectionReference<Map<String, dynamic>> get _audit =>
      _db.collection(AppConstants.auditCollection);

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(AppConstants.usersCollection);

  String get _userEmail {
    try {
      return FirebaseAuth.instance.currentUser?.email ?? '';
    } catch (_) {
      return '';
    }
  }

  Stream<MedicinesSnapshot> watchMedicinesSnapshot() {
    return _medicines.orderBy('Name').snapshots().map((snapshot) {
      return MedicinesSnapshot(
        items: snapshot.docs.map(Medicine.fromFirestore).toList(),
        isFromCache: snapshot.metadata.isFromCache,
      );
    });
  }

  Stream<List<Medicine>> watchMedicines() {
    return watchMedicinesSnapshot().map((snapshot) => snapshot.items);
  }

  Stream<List<SoldMedicine>> watchSoldMedicines() {
    return _sold.snapshots().map((snapshot) {
      final items = snapshot.docs.map(SoldMedicine.fromFirestore).toList();
      items.sort((a, b) => _parseDate(b.date).compareTo(_parseDate(a.date)));
      return items;
    });
  }

  DateTime _parseDate(String value) {
    return Medicine.parseDate(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }

  Stream<List<RequestedMedicine>> watchRequestedMedicines() {
    return _requested.snapshots().map((snapshot) {
      final items = snapshot.docs.map(RequestedMedicine.fromFirestore).toList();
      items.sort((a, b) {
        if (a.fulfilled != b.fulfilled) {
          return a.fulfilled ? 1 : -1;
        }
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
      return items;
    });
  }

  Stream<List<AuditLog>> watchAuditLogs({int limit = 200}) {
    return _audit
        .orderBy('Created At', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(AuditLog.fromFirestore).toList());
  }

  Stream<UserRole> watchUserRole(String uid) {
    if (uid.trim().isEmpty) return Stream.value(UserRole.admin);
    return _users.doc(uid).snapshots().map((doc) {
      final raw = doc.data()?['role'];
      return userRoleFromString(raw?.toString());
    });
  }

  Future<void> setUserRole({required String uid, required UserRole role}) async {
    await _users.doc(uid).set({'role': role.firestoreValue}, SetOptions(merge: true));
  }

  Future<void> _ensureUniqueFields(Medicine medicine) async {
    if (medicine.code != 0) {
      final codeQuery = await _medicines
          .where('Code', isEqualTo: medicine.code)
          .limit(2)
          .get();
      final conflict = codeQuery.docs.any((doc) => doc.id != medicine.id);
      if (conflict) {
        throw StateError('كود الدواء مستخدم بالفعل.');
      }
    }
    final barcode = medicine.barcode.trim();
    if (barcode.isNotEmpty) {
      final barcodeQuery = await _medicines
          .where('Barcode', isEqualTo: barcode)
          .limit(2)
          .get();
      final conflict = barcodeQuery.docs.any((doc) => doc.id != medicine.id);
      if (conflict) {
        throw StateError('الباركود مستخدم بالفعل لدواء آخر.');
      }
    }
  }

  AuditLog _buildAudit({
    required String action,
    String entityId = '',
    String entityName = '',
    String details = '',
  }) {
    return AuditLog(
      action: action,
      entityId: entityId,
      entityName: entityName,
      details: details,
      userEmail: _userEmail,
      createdAt: DateTime.now(),
    );
  }

  Future<void> _logAudit(AuditLog log) async {
    await _audit.add(log.toMap());
  }

  Future<void> addMedicine(Medicine medicine) async {
    await _ensureUniqueFields(medicine);
    final ref = await _medicines.add(medicine.toMap());
    await _logAudit(
      _buildAudit(
        action: 'add',
        entityId: ref.id,
        entityName: medicine.name,
        details: 'إضافة دواء للكود ${medicine.code} بكمية ${medicine.quantity}.',
      ),
    );
  }

  Future<void> updateMedicine(Medicine medicine) async {
    if (medicine.id.isEmpty) {
      throw ArgumentError('معرّف الدواء مطلوب للتحديث.');
    }
    await _ensureUniqueFields(medicine);
    await _medicines.doc(medicine.id).update(medicine.toMap());
    await _logAudit(
      _buildAudit(
        action: 'update',
        entityId: medicine.id,
        entityName: medicine.name,
        details: 'تحديث بيانات الدواء (الكمية ${medicine.quantity}).',
      ),
    );
  }

  Future<void> deleteMedicine(String medicineId) async {
    String name = '';
    try {
      final doc = await _medicines.doc(medicineId).get();
      name = Medicine.fromFirestore(doc).name;
    } catch (_) {
      // Best effort only for audit details.
    }
    await _medicines.doc(medicineId).delete();
    await _logAudit(
      _buildAudit(
        action: 'delete',
        entityId: medicineId,
        entityName: name,
        details: 'حذف دواء من المخزون.',
      ),
    );
  }

  Future<void> dispenseMedicine({
    required Medicine medicine,
    required String patientName,
    required int quantity,
    required String date,
  }) async {
    if (medicine.id.isEmpty) {
      throw ArgumentError('معرّف الدواء غير صالح.');
    }
    if (quantity <= 0) {
      throw ArgumentError('الكمية يجب أن تكون أكبر من صفر.');
    }

    final medicineRef = _medicines.doc(medicine.id);
    final soldRef = _sold.doc();
    final auditRef = _audit.doc();

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(medicineRef);
      if (!snapshot.exists) {
        throw StateError('هذا الدواء لم يعد موجودًا في المخزون.');
      }

      final current = Medicine.fromFirestore(snapshot);
      final remaining = current.remaining;
      if (quantity > remaining) {
        throw StateError('الكمية المطلوبة أكبر من المتاح ($remaining).');
      }
      if (current.isExpired) {
        throw StateError('هذا الدواء منتهي الصلاحية ولا يمكن صرفه.');
      }

      final updatedSold = current.sold + quantity;
      final updates = <String, dynamic>{'Sold': updatedSold};

      // FEFO: deduct earliest-expiring batches first when batch data exists.
      if (current.batches.isNotEmpty) {
        updates['Batches'] =
            current.deductFromBatchesFefo(quantity).map((b) => b.toMap()).toList(growable: false);
      }
      transaction.update(medicineRef, updates);

      final totalPrice = current.price * quantity;
      final totalCost = current.cost * quantity;
      final soldMedicine = SoldMedicine(
        medicineId: current.id,
        medicineName: current.name,
        patientName: patientName,
        api: current.api,
        date: date,
        code: current.code,
        quantity: quantity,
        unitPrice: current.price,
        unitCost: current.cost,
        totalPrice: totalPrice,
        totalCost: totalCost,
      );
      transaction.set(soldRef, soldMedicine.toMap());
      transaction.set(
        auditRef,
        _buildAudit(
          action: 'dispense',
          entityId: current.id,
          entityName: current.name,
          details: 'صرف $quantity للمريض "$patientName" بإجمالي $totalPrice ج.م.',
        ).toMap(),
      );
    });
  }

  Future<void> returnSoldMedicine(SoldMedicine item, {String reason = ''}) async {
    if (item.id.isEmpty) {
      throw ArgumentError('معرّف عملية الصرف غير صالح.');
    }
    if (item.quantity <= 0) {
      throw ArgumentError('كمية المرتجع غير صالحة.');
    }

    DocumentReference<Map<String, dynamic>>? medicineRef;
    if (item.medicineId.isNotEmpty) {
      medicineRef = _medicines.doc(item.medicineId);
    } else if (item.code != 0) {
      final query = await _medicines.where('Code', isEqualTo: item.code).limit(1).get();
      if (query.docs.isNotEmpty) medicineRef = query.docs.first.reference;
    }
    if (medicineRef == null) {
      throw StateError('تعذر العثور على الدواء المرتبط بعملية الصرف.');
    }

    final soldRef = _sold.doc(item.id);
    final auditRef = _audit.doc();
    final targetMedicineRef = medicineRef;

    await _db.runTransaction((transaction) async {
      final soldSnapshot = await transaction.get(soldRef);
      if (!soldSnapshot.exists) {
        throw StateError('عملية الصرف غير موجودة.');
      }
      final currentSold = SoldMedicine.fromFirestore(soldSnapshot);
      if (currentSold.returned) {
        throw StateError('تم إرجاع هذه العملية بالفعل.');
      }

      final medicineSnapshot = await transaction.get(targetMedicineRef);
      if (!medicineSnapshot.exists) {
        throw StateError('الدواء غير موجود في المخزون.');
      }
      final current = Medicine.fromFirestore(medicineSnapshot);
      final restoredSold = math.max(0, current.sold - item.quantity);
      final updates = <String, dynamic>{'Sold': restoredSold};

      if (current.batches.isNotEmpty) {
        final batches = current.batches.toList()
          ..add(
            MedicineBatch(
              id: 'return-${DateTime.now().millisecondsSinceEpoch}',
              quantity: item.quantity,
              expiryDate: current.expiryDate,
              cost: item.unitCost > 0 ? item.unitCost : current.cost,
            ),
          );
        updates['Batches'] = batches.map((b) => b.toMap()).toList(growable: false);
      }
      transaction.update(targetMedicineRef, updates);

      final now = DateTime.now();
      final dateStr = '${now.day.toString().padLeft(2, '0')}/'
          '${now.month.toString().padLeft(2, '0')}/'
          '${now.year}';
      transaction.update(soldRef, {'Returned': true, 'Returned At': dateStr});
      transaction.set(
        auditRef,
        _buildAudit(
          action: 'return',
          entityId: current.id,
          entityName: current.name,
          details: 'إرجاع ${item.quantity} من عملية صرف المريض "${item.patientName}"'
              '${reason.trim().isEmpty ? '' : ' - السبب: ${reason.trim()}'}',
        ).toMap(),
      );
    });
  }

  Future<void> adjustStock({
    required Medicine medicine,
    required int delta,
    required String reason,
  }) async {
    if (medicine.id.isEmpty) {
      throw ArgumentError('معرّف الدواء غير صالح.');
    }
    if (delta == 0) {
      throw ArgumentError('التعديل يجب أن يكون مختلفًا عن صفر.');
    }
    if (reason.trim().isEmpty) {
      throw ArgumentError('سبب التسوية مطلوب.');
    }

    final medicineRef = _medicines.doc(medicine.id);
    final auditRef = _audit.doc();

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(medicineRef);
      if (!snapshot.exists) {
        throw StateError('هذا الدواء لم يعد موجودًا في المخزون.');
      }
      final current = Medicine.fromFirestore(snapshot);
      final newQuantity = current.quantity + delta;
      if (newQuantity < current.sold) {
        throw StateError('لا يمكن أن يقل إجمالي الكمية عن الكمية المصروفة (${current.sold}).');
      }
      if (newQuantity < 0) {
        throw StateError('الكمية الناتجة غير صالحة.');
      }

      final updates = <String, dynamic>{'Quantity': newQuantity};
      if (current.batches.isNotEmpty) {
        if (delta > 0) {
          final batches = current.batches.toList()
            ..add(
              MedicineBatch(
                id: 'adjust-${DateTime.now().millisecondsSinceEpoch}',
                quantity: delta,
                expiryDate: current.expiryDate,
                cost: current.cost,
              ),
            );
          updates['Batches'] = batches.map((b) => b.toMap()).toList(growable: false);
        } else {
          updates['Batches'] = current
              .deductFromBatchesFefo(-delta)
              .map((b) => b.toMap())
              .toList(growable: false);
        }
      }
      transaction.update(medicineRef, updates);
      transaction.set(
        auditRef,
        _buildAudit(
          action: 'adjust',
          entityId: current.id,
          entityName: current.name,
          details: 'تسوية المخزون بمقدار ${delta > 0 ? '+' : ''}$delta - $reason',
        ).toMap(),
      );
    });
  }

  /// Imports medicines that do not already exist by code or name.
  /// Returns the number of newly inserted records.
  Future<int> importMedicines(List<Medicine> imported, {String source = ''}) async {
    if (imported.isEmpty) return 0;
    final existing = await _medicines.get();
    final existingCodes = <int>{};
    final existingNames = <String>{};
    for (final doc in existing.docs) {
      final item = Medicine.fromFirestore(doc);
      if (item.code != 0) existingCodes.add(item.code);
      if (item.name.trim().isNotEmpty) existingNames.add(item.name.trim().toLowerCase());
    }

    final toAdd = <Medicine>[];
    final seenCodes = <int>{};
    final seenNames = <String>{};
    for (final item in imported) {
      final name = item.name.trim().toLowerCase();
      if (name.isEmpty) continue;
      if (item.code != 0 && (existingCodes.contains(item.code) || seenCodes.contains(item.code))) {
        continue;
      }
      if (existingNames.contains(name) || seenNames.contains(name)) continue;
      toAdd.add(item);
      if (item.code != 0) seenCodes.add(item.code);
      seenNames.add(name);
    }
    if (toAdd.isEmpty) return 0;

    const chunkSize = 400;
    for (var start = 0; start < toAdd.length; start += chunkSize) {
      final end = math.min(start + chunkSize, toAdd.length);
      final batch = _db.batch();
      for (final item in toAdd.sublist(start, end)) {
        batch.set(_medicines.doc(), item.toMap());
      }
      await batch.commit();
    }

    await _logAudit(
      _buildAudit(
        action: 'import',
        entityName: source.isEmpty ? 'كتالوج الأدوية' : source,
        details: 'استيراد ${toAdd.length} دواء جديد.',
      ),
    );
    return toAdd.length;
  }

  Future<void> addRequestedMedicine(RequestedMedicine medicine) async {
    await _requested.add(medicine.toMap());
  }

  Future<void> setRequestedMedicineFulfilled({
    required String id,
    required bool fulfilled,
  }) async {
    await _requested.doc(id).update({'fulfilled': fulfilled});
  }

  Future<void> deleteRequestedMedicine(String id) async {
    await _requested.doc(id).delete();
  }

  /// Client-side search for small datasets. Matches name, API, code, barcode,
  /// or category.
  List<Medicine> searchMedicines(List<Medicine> medicines, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return medicines;
    return medicines.where((medicine) {
      final name = medicine.name.toLowerCase();
      final api = medicine.api.toLowerCase();
      final code = medicine.code.toString();
      final barcode = medicine.barcode.toLowerCase();
      final category = medicine.category.toLowerCase();
      return name.contains(q) ||
          api.contains(q) ||
          code.contains(q) ||
          barcode.contains(q) ||
          category.contains(q);
    }).toList();
  }
}
