import 'dart:async';

import 'package:pharmacy/models/requested_medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/viewmodels/base_view_model.dart';

class RequestedMedicinesViewModel extends BaseViewModel {
  RequestedMedicinesViewModel(this._service);
  final PharmacyService _service;
  StreamSubscription<List<RequestedMedicine>>? _sub;

  List<RequestedMedicine> _items = const [];
  bool _isReady = false;
  Object? _error;

  List<RequestedMedicine> get items => _items;
  List<RequestedMedicine> get pending => _items.where((e) => !e.fulfilled).toList(growable: false);
  List<RequestedMedicine> get done => _items.where((e) => e.fulfilled).toList(growable: false);
  bool get isReady => _isReady;
  Object? get streamError => _error;

  void start() {
    _sub ??= _service.watchRequestedMedicines().listen(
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

  Future<void> add({required String medicineName, required String patientName, required int quantity}) {
    return _service.addRequestedMedicine(RequestedMedicine(
      medicineName: medicineName,
      patientName: patientName,
      quantity: quantity,
      createdAt: DateTime.now(),
    ));
  }

  Future<void> toggleFulfilled(RequestedMedicine item) {
    return _service.setRequestedMedicineFulfilled(id: item.id, fulfilled: !item.fulfilled);
  }

  Future<void> delete(String id) => _service.deleteRequestedMedicine(id);

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
