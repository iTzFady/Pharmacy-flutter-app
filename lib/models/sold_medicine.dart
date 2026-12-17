import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pharmacy/models/medicine.dart';

class SoldMedicine {
  final String id;
  final String medicineId;
  final String medicineName;
  final String patientName;
  final String api;
  final String date;
  final int code;
  final int quantity;
  final double unitPrice;
  final double unitCost;
  final double totalPrice;
  final double totalCost;
  final bool returned;
  final String returnedAt;

  const SoldMedicine({
    this.id = '',
    this.medicineId = '',
    required this.medicineName,
    required this.patientName,
    required this.api,
    required this.date,
    required this.code,
    required this.quantity,
    this.unitPrice = 0,
    this.unitCost = 0,
    this.totalPrice = 0,
    this.totalCost = 0,
    this.returned = false,
    this.returnedAt = '',
  });

  double get effectiveTotalPrice => totalPrice > 0 ? totalPrice : unitPrice * quantity;
  double get effectiveTotalCost => totalCost > 0 ? totalCost : unitCost * quantity;
  double get profit => effectiveTotalPrice - effectiveTotalCost;
  DateTime? get parsedDate => Medicine.parseDate(date);

  static int _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }

  static double _readDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? 0;
    return 0;
  }

  static bool _readBool(dynamic value) {
    if (value is bool) return value;
    if (value is String) return value.toLowerCase() == 'true';
    return false;
  }

  static String _readString(dynamic value) {
    if (value == null) return '';
    return value.toString().trim();
  }

  factory SoldMedicine.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? <String, dynamic>{};
    return SoldMedicine.fromMap(data, id: snapshot.id);
  }

  factory SoldMedicine.fromMap(Map<String, dynamic> json, {String id = ''}) {
    return SoldMedicine(
      id: id,
      medicineId: _readString(json['MedicineId']),
      medicineName: _readString(json['Product Name']),
      // Backward compat for old typo key
      patientName: _readString(json['Patient Name']).isNotEmpty
          ? _readString(json['Patient Name'])
          : _readString(json['Paitient Name']),
      api: _readString(json['API']),
      date: _readString(json['Purchase Date']),
      code: _readInt(json['Code']),
      quantity: _readInt(json['Sold']),
      unitPrice: _readDouble(json['Unit Price'] ?? json['Price']),
      unitCost: _readDouble(json['Unit Cost']),
      totalPrice: _readDouble(json['Total Price'] ?? json['Total']),
      totalCost: _readDouble(json['Total Cost']),
      returned: _readBool(json['Returned']),
      returnedAt: _readString(json['Returned At']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'MedicineId': medicineId,
      'Product Name': medicineName,
      // Keep old key for compatibility with any old data readers
      'Paitient Name': patientName,
      'Patient Name': patientName,
      'API': api,
      'Purchase Date': date,
      'Code': code,
      'Sold': quantity,
      'Unit Price': unitPrice,
      'Unit Cost': unitCost,
      'Total Price': totalPrice,
      'Total Cost': totalCost,
      'Returned': returned,
      'Returned At': returnedAt,
    };
  }

  SoldMedicine copyWith({
    String? id,
    String? medicineId,
    String? medicineName,
    String? patientName,
    String? api,
    String? date,
    int? code,
    int? quantity,
    double? unitPrice,
    double? unitCost,
    double? totalPrice,
    double? totalCost,
    bool? returned,
    String? returnedAt,
  }) {
    return SoldMedicine(
      id: id ?? this.id,
      medicineId: medicineId ?? this.medicineId,
      medicineName: medicineName ?? this.medicineName,
      patientName: patientName ?? this.patientName,
      api: api ?? this.api,
      date: date ?? this.date,
      code: code ?? this.code,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      unitCost: unitCost ?? this.unitCost,
      totalPrice: totalPrice ?? this.totalPrice,
      totalCost: totalCost ?? this.totalCost,
      returned: returned ?? this.returned,
      returnedAt: returnedAt ?? this.returnedAt,
    );
  }
}
