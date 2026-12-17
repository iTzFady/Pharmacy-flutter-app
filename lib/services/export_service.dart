import 'dart:convert';
import 'dart:math' as math;

import 'package:pharmacy/models/audit_log.dart';
import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/models/sold_medicine.dart';

class ExportService {
  static String _cell(Object? value) {
    final text = value == null ? '' : value.toString();
    if (text.contains(',') || text.contains('"') || text.contains('\n') || text.contains('\r')) {
      return '"${text.replaceAll('"', '""')}"';
    }
    return text;
  }

  static String _csv(List<List<Object?>> rows) {
    // BOM helps Excel display Arabic correctly.
    return '\uFEFF${rows.map((row) => row.map(_cell).join(',')).join('\r\n')}';
  }

  static String _money(double value) => value.toStringAsFixed(2);

  static String medicinesCsv(List<Medicine> items) {
    final rows = <List<Object?>>[
      [
        'الاسم',
        'المادة الفعالة',
        'الكود',
        'الباركود',
        'التصنيف',
        'الكمية',
        'المصروف',
        'المتبقي',
        'سعر البيع',
        'سعر التكلفة',
        'تاريخ الإضافة',
        'تاريخ الصلاحية',
        'حد التنبيه',
      ],
      for (final item in items)
        [
          item.name,
          item.api,
          item.code,
          item.barcode,
          item.category,
          item.quantity,
          item.sold,
          item.remaining,
          _money(item.price),
          _money(item.cost),
          item.entryDate,
          item.expiryDate,
          item.lowStockThreshold,
        ],
    ];
    return _csv(rows);
  }

  static String soldCsv(List<SoldMedicine> items) {
    final rows = <List<Object?>>[
      [
        'اسم الدواء',
        'المادة الفعالة',
        'المريض',
        'التاريخ',
        'الكود',
        'الكمية',
        'سعر الوحدة',
        'إجمالي البيع',
        'إجمالي التكلفة',
        'الربح',
        'مرتجع',
        'تاريخ الإرجاع',
      ],
      for (final item in items)
        [
          item.medicineName,
          item.api,
          item.patientName,
          item.date,
          item.code,
          item.quantity,
          _money(item.unitPrice),
          _money(item.effectiveTotalPrice),
          _money(item.effectiveTotalCost),
          _money(item.profit),
          item.returned ? 'نعم' : 'لا',
          item.returnedAt,
        ],
    ];
    return _csv(rows);
  }

  static String auditCsv(List<AuditLog> items) {
    final rows = <List<Object?>>[
      ['العملية', 'الدواء', 'التفاصيل', 'المستخدم', 'التاريخ'],
      for (final item in items)
        [
          item.actionLabel,
          item.entityName,
          item.details,
          item.userEmail,
          item.createdAt == null ? '' : item.createdAt!.toIso8601String(),
        ],
    ];
    return _csv(rows);
  }

  static String reorderCsv(List<Medicine> items) {
    final rows = <List<Object?>>[
      ['الدواء', 'المادة الفعالة', 'المتبقي', 'حد التنبيه', 'الصلاحية', 'الكمية المقترحة للطلب'],
      for (final item in items)
        [
          item.name,
          item.api,
          item.remaining,
          item.lowStockThreshold,
          item.expiryDate,
          math.max(10, item.lowStockThreshold * 2 - item.remaining),
        ],
    ];
    return _csv(rows);
  }

  static String backupJson({
    required List<Medicine> medicines,
    required List<SoldMedicine> sold,
  }) {
    final data = {
      'exportedAt': DateTime.now().toIso8601String(),
      'medicines': medicines.map((m) => m.toMap()).toList(),
      'sold': sold.map((s) => s.toMap()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  static List<Medicine> parseBackupMedicines(String raw) {
    final decoded = jsonDecode(raw);
    dynamic list;
    if (decoded is Map) {
      list = decoded['medicines'] ?? decoded['Medicines'];
    } else if (decoded is List) {
      list = decoded;
    }
    if (list is! List) {
      throw const FormatException('النسخة الاحتياطية لا تحتوي على قائمة أدوية صالحة.');
    }
    final result = <Medicine>[];
    for (final item in list) {
      if (item is! Map) continue;
      final medicine = Medicine.fromMap(Map<String, dynamic>.from(item));
      if (medicine.name.trim().isEmpty) continue;
      result.add(medicine);
    }
    if (result.isEmpty) {
      throw const FormatException('لم يتم العثور على أدوية صالحة داخل الملف.');
    }
    return result;
  }

  static String receiptText({
    required SoldMedicine item,
    String pharmacyName = 'صيدلية',
  }) {
    final buffer = StringBuffer()
      ..writeln(pharmacyName)
      ..writeln('فاتورة صرف رقم: ${item.id.isEmpty ? '-' : item.id}')
      ..writeln('التاريخ: ${item.date}')
      ..writeln('المريض: ${item.patientName.isEmpty ? 'غير محدد' : item.patientName}')
      ..writeln('--------------------------------')
      ..writeln('${item.medicineName} × ${item.quantity}')
      ..writeln('سعر الوحدة: ${_money(item.unitPrice)} ج.م')
      ..writeln('الإجمالي: ${_money(item.effectiveTotalPrice)} ج.م')
      ..writeln('--------------------------------')
      ..writeln(item.returned ? 'الحالة: مرتجع' : 'شكرًا لتعاملكم معنا');
    return buffer.toString();
  }
}
