import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pharmacy/constants/app_constants.dart';
import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/models/requested_medicine.dart';
import 'package:pharmacy/models/sold_medicine.dart';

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

  Stream<List<Medicine>> watchMedicines() {
    return _medicines.orderBy('Name').snapshots().map(
          (snapshot) => snapshot.docs.map(Medicine.fromFirestore).toList(),
        );
  }

  Stream<List<SoldMedicine>> watchSoldMedicines() {
    return _sold.snapshots().map((snapshot) {
      final items = snapshot.docs.map(SoldMedicine.fromFirestore).toList();
      items.sort((a, b) => _parseDate(b.date).compareTo(_parseDate(a.date)));
      return items;
    });
  }

  DateTime _parseDate(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return DateTime.fromMillisecondsSinceEpoch(0);
    final normalized = trimmed.replaceAll('-', '/');
    final parts = normalized.split('/');
    if (parts.length == 3) {
      if (parts[0].length == 4) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final d = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) return DateTime(y, m, d);
      } else {
        final d = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final y = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) return DateTime(y, m, d);
      }
    }
    return DateTime.tryParse(trimmed) ?? DateTime.fromMillisecondsSinceEpoch(0);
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

  Future<void> addMedicine(Medicine medicine) async {
    await _medicines.add(medicine.toMap());
  }

  Future<void> updateMedicine(Medicine medicine) async {
    if (medicine.id.isEmpty) {
      throw ArgumentError('معرّف الدواء مطلوب للتحديث.');
    }
    await _medicines.doc(medicine.id).update(medicine.toMap());
  }

  Future<void> deleteMedicine(String medicineId) async {
    await _medicines.doc(medicineId).delete();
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

      final updatedSold = current.sold + quantity;
      transaction.update(medicineRef, {'Sold': updatedSold});

      final soldMedicine = SoldMedicine(
        medicineName: current.name,
        patientName: patientName,
        api: current.api,
        date: date,
        code: current.code,
        quantity: quantity,
      );
      transaction.set(soldRef, soldMedicine.toMap());
    });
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

  /// Client-side search for small datasets. Matches name, API, or code.
  List<Medicine> searchMedicines(List<Medicine> medicines, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return medicines;
    return medicines.where((medicine) {
      final name = medicine.name.toLowerCase();
      final api = medicine.api.toLowerCase();
      final code = medicine.code.toString();
      return name.contains(q) || api.contains(q) || code.contains(q);
    }).toList();
  }
}
