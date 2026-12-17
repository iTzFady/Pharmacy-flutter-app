import 'dart:async';

import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/viewmodels/base_view_model.dart';

class InventoryViewModel extends BaseViewModel {
  InventoryViewModel(this._service);

  final PharmacyService _service;
  StreamSubscription<List<Medicine>>? _subscription;

  List<Medicine> _medicines = const [];
  String _query = '';
  bool _isReady = false;
  Object? _streamError;

  List<Medicine> get medicines => _medicines;
  String get query => _query;
  bool get isReady => _isReady;
  Object? get streamError => _streamError;

  List<Medicine> get filteredMedicines => _service.searchMedicines(_medicines, _query);

  int get availableCount => _medicines.where((m) => !m.isOutOfStock).length;
  int get attentionCount => _medicines
      .where((m) => !m.isOutOfStock && (m.isLowStock || m.isExpiringSoon || m.isExpired))
      .length;
  int get outOfStockCount => _medicines.where((m) => m.isOutOfStock).length;

  void start() {
    _subscription ??= _service.watchMedicines().listen(
      (items) {
        _medicines = items;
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

  void clearQuery() => setQuery('');

  Future<void> deleteMedicine(String id) => _service.deleteMedicine(id);

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
