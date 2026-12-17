import 'dart:async';

import 'package:pharmacy/models/sold_medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/viewmodels/base_view_model.dart';

class SoldHistoryViewModel extends BaseViewModel {
  SoldHistoryViewModel(this._service);
  final PharmacyService _service;
  StreamSubscription<List<SoldMedicine>>? _sub;

  List<SoldMedicine> _items = const [];
  String _query = '';
  bool _isReady = false;
  Object? _error;

  List<SoldMedicine> get items => _items;
  String get query => _query;
  bool get isReady => _isReady;
  Object? get streamError => _error;

  int get returnedCount => _items.where((item) => item.returned).length;

  List<SoldMedicine> get filteredItems {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _items;
    return _items.where((item) {
      return item.medicineName.toLowerCase().contains(q) ||
          item.patientName.toLowerCase().contains(q) ||
          item.api.toLowerCase().contains(q) ||
          item.code.toString().contains(q);
    }).toList(growable: false);
  }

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

  void clearQuery() => setQuery('');

  Future<String?> returnItem(SoldMedicine item, {String reason = ''}) async {
    try {
      setLoading(true);
      setError(null);
      await _service.returnSoldMedicine(item, reason: reason);
      return null;
    } catch (e) {
      final message = e is StateError
          ? e.message
          : e is ArgumentError
              ? (e.message?.toString() ?? 'بيانات المرتجع غير صالحة.')
              : 'تعذر تسجيل المرتجع. حاول مرة أخرى.';
      setError(message);
      return message;
    } finally {
      setLoading(false);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
