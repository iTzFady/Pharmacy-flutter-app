import 'dart:async';
import 'dart:math' as math;

import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/models/sold_medicine.dart';
import 'package:pharmacy/services/export_service.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/viewmodels/base_view_model.dart';

enum ReportPeriod { today, week, month, all }

extension ReportPeriodX on ReportPeriod {
  String get label {
    switch (this) {
      case ReportPeriod.today:
        return 'اليوم';
      case ReportPeriod.week:
        return 'آخر 7 أيام';
      case ReportPeriod.month:
        return 'آخر 30 يومًا';
      case ReportPeriod.all:
        return 'كل الفترات';
    }
  }
}

class TopMedicine {
  const TopMedicine({
    required this.name,
    required this.quantity,
    required this.revenue,
  });

  final String name;
  final int quantity;
  final double revenue;
}

class ReportsViewModel extends BaseViewModel {
  ReportsViewModel(this._service);

  final PharmacyService _service;
  StreamSubscription<List<Medicine>>? _medicinesSub;
  StreamSubscription<List<SoldMedicine>>? _soldSub;

  List<Medicine> _medicines = const [];
  List<SoldMedicine> _sold = const [];
  bool _medicinesReady = false;
  bool _soldReady = false;
  Object? _error;
  ReportPeriod _period = ReportPeriod.month;

  bool get isReady => _medicinesReady && _soldReady;
  Object? get streamError => _error;
  ReportPeriod get period => _period;
  List<Medicine> get medicines => _medicines;

  DateTime? get fromDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_period) {
      case ReportPeriod.today:
        return today;
      case ReportPeriod.week:
        return today.subtract(const Duration(days: 6));
      case ReportPeriod.month:
        return today.subtract(const Duration(days: 29));
      case ReportPeriod.all:
        return null;
    }
  }

  List<SoldMedicine> get soldInPeriod {
    final from = fromDate;
    if (from == null) return _sold;
    return _sold.where((item) {
      final date = item.parsedDate;
      return date != null && !date.isBefore(from);
    }).toList(growable: false);
  }

  List<SoldMedicine> get activeSales => soldInPeriod.where((item) => !item.returned).toList(growable: false);

  Medicine? _matchingMedicine(SoldMedicine item) {
    for (final medicine in _medicines) {
      if (item.medicineId.isNotEmpty && medicine.id == item.medicineId) return medicine;
    }
    for (final medicine in _medicines) {
      if (item.code != 0 && medicine.code == item.code) return medicine;
    }
    for (final medicine in _medicines) {
      if (medicine.name.trim() == item.medicineName.trim()) return medicine;
    }
    return null;
  }

  /// Uses stored sale price, falling back to current medicine price for
  /// legacy sales created before prices were tracked.
  double saleRevenue(SoldMedicine item) {
    if (item.effectiveTotalPrice > 0) return item.effectiveTotalPrice;
    final medicine = _matchingMedicine(item);
    return (medicine?.price ?? 0) * item.quantity;
  }

  double saleCost(SoldMedicine item) {
    if (item.effectiveTotalCost > 0) return item.effectiveTotalCost;
    final medicine = _matchingMedicine(item);
    return (medicine?.cost ?? 0) * item.quantity;
  }

  double get totalRevenue => activeSales.fold<double>(0, (sum, item) => sum + saleRevenue(item));
  double get totalCost => activeSales.fold<double>(0, (sum, item) => sum + saleCost(item));
  double get profit => totalRevenue - totalCost;
  int get itemsSold => activeSales.fold<int>(0, (sum, item) => sum + item.quantity);
  int get transactionCount => activeSales.length;

  List<TopMedicine> get topMedicines {
    final grouped = <String, TopMedicine>{};
    for (final item in activeSales) {
      final name = item.medicineName.trim().isEmpty ? 'دواء' : item.medicineName.trim();
      final existing = grouped[name];
      grouped[name] = TopMedicine(
        name: name,
        quantity: (existing?.quantity ?? 0) + item.quantity,
        revenue: (existing?.revenue ?? 0) + saleRevenue(item),
      );
    }
    final list = grouped.values.toList()
      ..sort((a, b) {
        final byRevenue = b.revenue.compareTo(a.revenue);
        return byRevenue != 0 ? byRevenue : b.quantity.compareTo(a.quantity);
      });
    return list.take(5).toList(growable: false);
  }

  List<Medicine> get outOfStockItems =>
      _medicines.where((m) => m.isOutOfStock).toList(growable: false);

  List<Medicine> get lowStockItems =>
      _medicines.where((m) => m.isLowStock).toList(growable: false);

  List<Medicine> get expiredItems =>
      _medicines.where((m) => m.isExpired && !m.isOutOfStock).toList(growable: false);

  List<Medicine> get expiringItems => _medicines
      .where((m) => m.isExpiringSoon && !m.isExpired && !m.isOutOfStock)
      .toList(growable: false);

  List<Medicine> get reorderItems {
    final items = _medicines
        .where((m) => m.isOutOfStock || m.isLowStock || m.isExpiringSoon || m.isExpired)
        .toList()
      ..sort((a, b) {
        final aUrgent = a.isOutOfStock || a.isExpired ? 0 : 1;
        final bUrgent = b.isOutOfStock || b.isExpired ? 0 : 1;
        final byUrgency = aUrgent.compareTo(bUrgent);
        return byUrgency != 0 ? byUrgency : a.remaining.compareTo(b.remaining);
      });
    return items;
  }

  int suggestedOrderQuantity(Medicine medicine) {
    return math.max(10, medicine.lowStockThreshold * 2 - medicine.remaining);
  }

  void start() {
    _medicinesSub ??= _service.watchMedicines().listen(
      (items) {
        _medicines = items;
        _medicinesReady = true;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        _medicinesReady = true;
        _error = e;
        notifyListeners();
      },
    );
    _soldSub ??= _service.watchSoldMedicines().listen(
      (items) {
        _sold = items;
        _soldReady = true;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        _soldReady = true;
        _error = e;
        notifyListeners();
      },
    );
  }

  void setPeriod(ReportPeriod value) {
    if (_period == value) return;
    _period = value;
    notifyListeners();
  }

  String exportSalesCsv() => ExportService.soldCsv(soldInPeriod);
  String exportMedicinesCsv() => ExportService.medicinesCsv(_medicines);
  String exportReorderCsv() => ExportService.reorderCsv(reorderItems);
  String exportBackupJson() => ExportService.backupJson(medicines: _medicines, sold: _sold);

  @override
  void dispose() {
    _medicinesSub?.cancel();
    _soldSub?.cancel();
    super.dispose();
  }
}
