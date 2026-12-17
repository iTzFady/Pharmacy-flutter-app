import 'package:cloud_firestore/cloud_firestore.dart';

class SoldMedicine {
  final String id;
  final String medicineName;
  final String patientName;
  final String api;
  final String date;
  final int code;
  final int quantity;

  const SoldMedicine({
    this.id = '',
    required this.medicineName,
    required this.patientName,
    required this.api,
    required this.date,
    required this.code,
    required this.quantity,
  });

  static int _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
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
      medicineName: _readString(json['Product Name']),
      // Backward compat for old typo key
      patientName: _readString(json['Patient Name']).isNotEmpty
          ? _readString(json['Patient Name'])
          : _readString(json['Paitient Name']),
      api: _readString(json['API']),
      date: _readString(json['Purchase Date']),
      code: _readInt(json['Code']),
      quantity: _readInt(json['Sold']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'Product Name': medicineName,
      // Keep old key for compatibility with any old data readers
      'Paitient Name': patientName,
      'Patient Name': patientName,
      'API': api,
      'Purchase Date': date,
      'Code': code,
      'Sold': quantity,
    };
  }
}
