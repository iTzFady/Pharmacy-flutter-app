import 'package:cloud_firestore/cloud_firestore.dart';

class RequestedMedicine {
  final String id;
  final String medicineName;
  final String patientName;
  final int quantity;
  final bool fulfilled;
  final DateTime? createdAt;

  const RequestedMedicine({
    this.id = '',
    required this.medicineName,
    required this.patientName,
    required this.quantity,
    this.fulfilled = false,
    this.createdAt,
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

  factory RequestedMedicine.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? <String, dynamic>{};
    return RequestedMedicine.fromMap(data, id: snapshot.id);
  }

  factory RequestedMedicine.fromMap(Map<String, dynamic> json, {String id = ''}) {
    DateTime? createdAt;
    final rawCreated = json['createdAt'];
    if (rawCreated is Timestamp) {
      createdAt = rawCreated.toDate();
    } else if (rawCreated is DateTime) {
      createdAt = rawCreated;
    }

    return RequestedMedicine(
      id: id,
      medicineName: _readString(json['Medicine name']),
      patientName: _readString(json['Patient name']),
      quantity: _readInt(json['Quantity']),
      fulfilled: json['fulfilled'] == true,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'Medicine name': medicineName,
      'Patient name': patientName,
      'Quantity': quantity,
      'fulfilled': fulfilled,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }

  RequestedMedicine copyWith({
    String? id,
    String? medicineName,
    String? patientName,
    int? quantity,
    bool? fulfilled,
    DateTime? createdAt,
  }) {
    return RequestedMedicine(
      id: id ?? this.id,
      medicineName: medicineName ?? this.medicineName,
      patientName: patientName ?? this.patientName,
      quantity: quantity ?? this.quantity,
      fulfilled: fulfilled ?? this.fulfilled,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
