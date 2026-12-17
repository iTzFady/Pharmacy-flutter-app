import 'package:cloud_firestore/cloud_firestore.dart';

class MedicineBatch {
  final String id;
  final int quantity;
  final String expiryDate;
  final double cost;

  const MedicineBatch({
    this.id = '',
    required this.quantity,
    required this.expiryDate,
    this.cost = 0,
  });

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

  DateTime? get expiryDateTime => Medicine.parseDate(expiryDate);

  factory MedicineBatch.fromMap(Map<String, dynamic> json, {String id = ''}) {
    return MedicineBatch(
      id: id.isEmpty ? (json['Id']?.toString() ?? '') : id,
      quantity: _readInt(json['Quantity']),
      expiryDate: (json['Expiry Date'] ?? json['Expiration Date'] ?? '').toString().trim(),
      cost: _readDouble(json['Cost']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'Id': id,
      'Quantity': quantity,
      'Expiry Date': expiryDate,
      'Cost': cost,
    };
  }

  MedicineBatch copyWith({
    String? id,
    int? quantity,
    String? expiryDate,
    double? cost,
  }) {
    return MedicineBatch(
      id: id ?? this.id,
      quantity: quantity ?? this.quantity,
      expiryDate: expiryDate ?? this.expiryDate,
      cost: cost ?? this.cost,
    );
  }
}

class Medicine {
  final String id;
  final String name;
  final String api;
  final String entryDate;
  final String expiryDate;
  final int quantity;
  final int code;
  final int sold;
  final double price;
  final double cost;
  final String category;
  final String barcode;
  final int lowStockThreshold;
  final List<MedicineBatch> batches;

  const Medicine({
    this.id = '',
    required this.name,
    required this.api,
    required this.entryDate,
    required this.expiryDate,
    required this.quantity,
    required this.code,
    required this.sold,
    this.price = 0,
    this.cost = 0,
    this.category = '',
    this.barcode = '',
    this.lowStockThreshold = 5,
    this.batches = const [],
  });

  int get remaining => quantity - sold;
  bool get isOutOfStock => remaining <= 0;
  bool get isLowStock => remaining > 0 && remaining <= lowStockThreshold;
  bool get hasBatches => batches.isNotEmpty;

  /// Batches that still have stock, ordered by earliest expiry first (FEFO).
  List<MedicineBatch> get fefoBatches {
    final available = batches.where((b) => b.quantity > 0).toList();
    available.sort((a, b) {
      final aDate = a.expiryDateTime ?? DateTime(9999);
      final bDate = b.expiryDateTime ?? DateTime(9999);
      return aDate.compareTo(bDate);
    });
    return available;
  }

  /// Pure helper: returns a copy with [amount] deducted from the earliest
  /// expiring batches first. Leftover stock (legacy records without batches)
  /// is simply ignored by batch accounting.
  List<MedicineBatch> deductFromBatchesFefo(int amount) {
    if (amount <= 0 || batches.isEmpty) return batches;
    var left = amount;
    final sorted = batches.toList()
      ..sort((a, b) {
        final aDate = a.expiryDateTime ?? DateTime(9999);
        final bDate = b.expiryDateTime ?? DateTime(9999);
        return aDate.compareTo(bDate);
      });
    final result = <MedicineBatch>[];
    for (final batch in sorted) {
      if (left <= 0 || batch.quantity <= 0) {
        result.add(batch);
        continue;
      }
      final take = batch.quantity < left ? batch.quantity : left;
      left -= take;
      final remainingQty = batch.quantity - take;
      if (remainingQty > 0) {
        result.add(batch.copyWith(quantity: remainingQty));
      }
    }
    return result;
  }

  double get stockValue => remaining > 0 ? remaining * price : 0;
  double get stockCostValue => remaining > 0 ? remaining * cost : 0;

  DateTime? get expiryDateTime => parseDate(expiryDate);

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

  /// Earliest expiry date among active batches, if any.
  DateTime? get earliestBatchExpiry {
    final active = fefoBatches;
    if (active.isEmpty) return null;
    return active.first.expiryDateTime;
  }

  static DateTime? parseDate(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;

    // Supports dd/MM/yyyy, d/M/yyyy, dd-MM-yyyy, yyyy-MM-dd, MM/yyyy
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

    if (parts.length == 2) {
      final first = int.tryParse(parts[0]);
      final second = int.tryParse(parts[1]);
      if (first != null && second != null) {
        // Treat a 4-digit first part as yyyy/MM, otherwise MM/yyyy.
        if (parts[0].length == 4) return DateTime(first, second, 1);
        if (parts[1].length == 4) return DateTime(second, first, 1);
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

  static double _readDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? 0;
    return 0;
  }

  static String _readString(dynamic value) {
    if (value == null) return '';
    return value.toString().trim();
  }

  static List<MedicineBatch> _readBatches(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((item) => MedicineBatch.fromMap(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  factory Medicine.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? <String, dynamic>{};
    return Medicine.fromMap(data, id: snapshot.id);
  }

  factory Medicine.fromMap(Map<String, dynamic> json, {String id = ''}) {
    final threshold = _readInt(json['LowStockThreshold'] ?? json['lowStockThreshold']);
    return Medicine(
      id: id,
      name: _readString(json['Name'] ?? json['name']),
      api: _readString(json['API'] ?? json['api']),
      entryDate: _readString(json['Date'] ?? json['entryDate']),
      expiryDate: _readString(json['Expiration Date'] ?? json['expiryDate']),
      quantity: _readInt(json['Quantity'] ?? json['quantity']),
      code: _readInt(json['Code'] ?? json['code']),
      sold: _readInt(json['Sold'] ?? json['sold']),
      price: _readDouble(json['Price'] ?? json['price']),
      cost: _readDouble(json['Cost'] ?? json['cost']),
      category: _readString(json['Category'] ?? json['category']),
      barcode: _readString(json['Barcode'] ?? json['barcode']),
      lowStockThreshold: threshold > 0 ? threshold : 5,
      batches: _readBatches(json['Batches'] ?? json['batches']),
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
      'Price': price,
      'Cost': cost,
      'Category': category,
      'Barcode': barcode,
      'LowStockThreshold': lowStockThreshold,
      'Batches': batches.map((b) => b.toMap()).toList(growable: false),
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
    double? price,
    double? cost,
    String? category,
    String? barcode,
    int? lowStockThreshold,
    List<MedicineBatch>? batches,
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
      price: price ?? this.price,
      cost: cost ?? this.cost,
      category: category ?? this.category,
      barcode: barcode ?? this.barcode,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      batches: batches ?? this.batches,
    );
  }
}
