import 'dart:async';

import 'package:pharmacy/models/sold_medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/viewmodels/base_view_model.dart';

enum PrescriptionPeriod { all, last7, last30 }

extension PrescriptionPeriodX on PrescriptionPeriod {
  String get label {
    switch (this) {
      case PrescriptionPeriod.all:
        return 'كل الفترات';
      case PrescriptionPeriod.last7:
        return 'آخر 7 أيام';
      case PrescriptionPeriod.last30:
        return 'آخر 30 يومًا';
    }
  }

  int? get days {
    switch (this) {
      case PrescriptionPeriod.all:
        return null;
      case PrescriptionPeriod.last7:
        return 7;
      case PrescriptionPeriod.last30:
        return 30;
    }
  }
}

class PatientPrescriptionGroup {
  const PatientPrescriptionGroup({required this.patientName, required this.items});
  final String patientName;
  final List<SoldMedicine> items;
  int get totalQuantity => items.fold<int>(0, (sum, item) => sum + item.quantity);
}

class PrescriptionsViewModel extends BaseViewModel {
  PrescriptionsViewModel(this._service);
  final PharmacyService _service;
  StreamSubscription<List<SoldMedicine>>? _sub;

  List<SoldMedicine> _items = const [];
  String _query = '';
  bool _isReady = false;
  Object? _error;
  PrescriptionPeriod _period = PrescriptionPeriod.all;

  bool get isReady => _isReady;
  Object? get streamError => _error;
  String get query => _query;
  PrescriptionPeriod get period => _period;

  List<SoldMedicine> _itemsInPeriod() {
    final days = _period.days;
    if (days == null) return _items;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final from = today.subtract(Duration(days: days));
    return _items.where((item) {
      final date = item.parsedDate;
      return date != null && !date.isBefore(from);
    }).toList(growable: false);
  }

  List<PatientPrescriptionGroup> get groups {
    final map = <String, List<SoldMedicine>>{};
    for (final item in _itemsInPeriod()) {
      final key = item.patientName.trim().isEmpty ? 'مريض غير محدد' : item.patientName.trim();
      map.putIfAbsent(key, () => <SoldMedicine>[]).add(item);
    }
    final entries = map.entries
        .map((e) => PatientPrescriptionGroup(patientName: e.key, items: List.unmodifiable(e.value)))
        .toList();
    entries.sort((a, b) => a.patientName.compareTo(b.patientName));
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return entries;
    return entries.where((entry) {
      final nameMatch = entry.patientName.toLowerCase().contains(q);
      final medMatch = entry.items.any((i) => i.medicineName.toLowerCase().contains(q) || i.api.toLowerCase().contains(q));
      return nameMatch || medMatch;
    }).toList(growable: false);
  }

  bool get hasData => _items.isNotEmpty;

  void start() {
    _sub ??= _service.watchSoldMedicines().listen(
      (items) {
        _items = items;
        _isReady = true;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        _isReady = true;
        _error = e;
        notifyListeners();
      },
    );
  }

  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    notifyListeners();
  }

  void setPeriod(PrescriptionPeriod value) {
    if (_period == value) return;
    _period = value;
    notifyListeners();
  }

  void clearQuery() => setQuery('');

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
