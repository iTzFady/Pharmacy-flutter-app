import 'dart:async';

import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/viewmodels/base_view_model.dart';

enum InventoryStatusFilter {
  all,
  available,
  lowStock,
  expiringSoon,
  expired,
  outOfStock,
}

extension InventoryStatusFilterX on InventoryStatusFilter {
  String get label {
    switch (this) {
      case InventoryStatusFilter.all:
        return 'الكل';
      case InventoryStatusFilter.available:
        return 'متاح';
      case InventoryStatusFilter.lowStock:
        return 'كمية منخفضة';
      case InventoryStatusFilter.expiringSoon:
        return 'قارب على الانتهاء';
      case InventoryStatusFilter.expired:
        return 'منتهي الصلاحية';
      case InventoryStatusFilter.outOfStock:
        return 'نفد المخزون';
    }
  }
}

enum InventorySort {
  name,
  expirySoonest,
  remainingLowest,
  priceHighest,
}

extension InventorySortX on InventorySort {
  String get label {
    switch (this) {
      case InventorySort.name:
        return 'الاسم';
      case InventorySort.expirySoonest:
        return 'أقرب صلاحية';
      case InventorySort.remainingLowest:
        return 'الأقل كمية';
      case InventorySort.priceHighest:
        return 'الأعلى سعرًا';
    }
  }
}

class InventoryViewModel extends BaseViewModel {
  InventoryViewModel(this._service);

  final PharmacyService _service;
  StreamSubscription<MedicinesSnapshot>? _subscription;

  List<Medicine> _medicines = const [];
  String _query = '';
  bool _isReady = false;
  bool _isFromCache = false;
  Object? _streamError;
  InventoryStatusFilter _statusFilter = InventoryStatusFilter.all;
  InventorySort _sort = InventorySort.name;
  String _category = '';

  List<Medicine> get medicines => _medicines;
  String get query => _query;
  bool get isReady => _isReady;
  bool get isFromCache => _isFromCache;
  Object? get streamError => _streamError;
  InventoryStatusFilter get statusFilter => _statusFilter;
  InventorySort get sort => _sort;
  String get category => _category;

  List<String> get categories {
    final values = _medicines
        .map((m) => m.category.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return values;
  }

  List<Medicine> get filteredMedicines {
    final searched = _service.searchMedicines(_medicines, _query);
    final filtered = searched.where((medicine) {
      if (_category.isNotEmpty && medicine.category.trim() != _category) return false;
      switch (_statusFilter) {
        case InventoryStatusFilter.all:
          return true;
        case InventoryStatusFilter.available:
          return !medicine.isOutOfStock &&
              !medicine.isLowStock &&
              !medicine.isExpiringSoon &&
              !medicine.isExpired;
        case InventoryStatusFilter.lowStock:
          return medicine.isLowStock;
        case InventoryStatusFilter.expiringSoon:
          return medicine.isExpiringSoon && !medicine.isExpired;
        case InventoryStatusFilter.expired:
          return medicine.isExpired;
        case InventoryStatusFilter.outOfStock:
          return medicine.isOutOfStock;
      }
    }).toList();

    filtered.sort((a, b) {
      switch (_sort) {
        case InventorySort.name:
          return a.name.compareTo(b.name);
        case InventorySort.expirySoonest:
          final aDate = a.expiryDateTime ?? DateTime(9999);
          final bDate = b.expiryDateTime ?? DateTime(9999);
          return aDate.compareTo(bDate);
        case InventorySort.remainingLowest:
          return a.remaining.compareTo(b.remaining);
        case InventorySort.priceHighest:
          return b.price.compareTo(a.price);
      }
    });
    return filtered;
  }

  /// Items that need reordering or expiry attention.
  List<Medicine> get reorderItems {
    final items = _medicines
        .where((m) => m.isOutOfStock || m.isLowStock || m.isExpiringSoon || m.isExpired)
        .toList()
      ..sort((a, b) {
        final aScore = (a.isOutOfStock || a.isExpired ? 0 : 1) * 1000 + a.remaining;
        final bScore = (b.isOutOfStock || b.isExpired ? 0 : 1) * 1000 + b.remaining;
        return aScore.compareTo(bScore);
      });
    return items;
  }

  int get availableCount => _medicines.where((m) => !m.isOutOfStock).length;
  int get attentionCount => _medicines
      .where((m) => !m.isOutOfStock && (m.isLowStock || m.isExpiringSoon || m.isExpired))
      .length;
  int get outOfStockCount => _medicines.where((m) => m.isOutOfStock).length;

  void start() {
    _subscription ??= _service.watchMedicinesSnapshot().listen(
      (snapshot) {
        _medicines = snapshot.items;
        _isFromCache = snapshot.isFromCache;
        _isReady = true;
        _streamError = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isReady = true;
        _streamError = error;
        notifyListeners();
      },
    );
  }

  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    notifyListeners();
  }

  void setStatusFilter(InventoryStatusFilter value) {
    if (_statusFilter == value) return;
    _statusFilter = value;
    notifyListeners();
  }

  void setSort(InventorySort value) {
    if (_sort == value) return;
    _sort = value;
    notifyListeners();
  }

  void setCategory(String value) {
    if (_category == value) return;
    _category = value;
    notifyListeners();
  }

  void resetFilters() {
    _statusFilter = InventoryStatusFilter.all;
    _category = '';
    _sort = InventorySort.name;
    notifyListeners();
  }

  void clearQuery() => setQuery('');

  Future<void> deleteMedicine(String id) => _service.deleteMedicine(id);

  Future<void> adjustStock({
    required Medicine medicine,
    required int delta,
    required String reason,
  }) {
    return _service.adjustStock(medicine: medicine, delta: delta, reason: reason);
  }

  Future<int> importMedicines(List<Medicine> medicines, {String source = ''}) {
    return _service.importMedicines(medicines, source: source);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
