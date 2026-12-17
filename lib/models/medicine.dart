import 'package:cloud_firestore/cloud_firestore.dart';

class Medicine {
  final String id;
  final String name;
  final String api;
  final String entryDate;
  final String expiryDate;
  final int quantity;
  final int code;
  final int sold;

  const Medicine({
    this.id = '',
    required this.name,
    required this.api,
    required this.entryDate,
    required this.expiryDate,
    required this.quantity,
    required this.code,
    required this.sold,
  });

  int get remaining => quantity - sold;
  bool get isOutOfStock => remaining <= 0;
  bool get isLowStock => remaining > 0 && remaining <= 5;

  DateTime? get expiryDateTime => _parseDate(expiryDate);

  int? get daysUntilExpiry {
    final date = expiryDateTime;
    if (date == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry = DateTime(date.year, date.month, date.day);
    return expiry.difference(today).inDays;
  }

  bool get isExpired {
    final days = daysUntilExpiry;
    return days != null && days < 0;
  }

  bool get isExpiringSoon {
    final days = daysUntilExpiry;
    return days != null && days >= 0 && days <= 30;
  }

  static DateTime? _parseDate(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;

    // Supports dd/MM/yyyy, d/M/yyyy, dd-MM-yyyy, yyyy-MM-dd
    final normalized = trimmed.replaceAll('-', '/');
    final parts = normalized.split('/');
    if (parts.length == 3) {
      if (parts[0].length == 4) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final d = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) {
          return DateTime(y, m, d);
        }
      } else {
        final d = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final y = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) {
          return DateTime(y, m, d);
        }
      }
    }

    return DateTime.tryParse(trimmed);
  }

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

  factory Medicine.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? <String, dynamic>{};
    return Medicine.fromMap(data, id: snapshot.id);
  }

  factory Medicine.fromMap(Map<String, dynamic> json, {String id = ''}) {
    return Medicine(
      id: id,
      name: _readString(json['Name']),
      api: _readString(json['API']),
      entryDate: _readString(json['Date']),
      expiryDate: _readString(json['Expiration Date']),
      quantity: _readInt(json['Quantity']),
      code: _readInt(json['Code']),
      sold: _readInt(json['Sold']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'Name': name,
      'API': api,
      'Date': entryDate,
      'Expiration Date': expiryDate,
      'Quantity': quantity,
      'Code': code,
      'Sold': sold,
    };
  }

  Medicine copyWith({
    String? id,
    String? name,
    String? api,
    String? entryDate,
    String? expiryDate,
    int? quantity,
    int? code,
    int? sold,
  }) {
    return Medicine(
      id: id ?? this.id,
      name: name ?? this.name,
      api: api ?? this.api,
      entryDate: entryDate ?? this.entryDate,
      expiryDate: expiryDate ?? this.expiryDate,
      quantity: quantity ?? this.quantity,
      code: code ?? this.code,
      sold: sold ?? this.sold,
    );
  }
}
