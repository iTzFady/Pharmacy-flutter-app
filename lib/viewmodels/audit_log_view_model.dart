import 'dart:async';

import 'package:pharmacy/models/audit_log.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/viewmodels/base_view_model.dart';

class AuditLogViewModel extends BaseViewModel {
  AuditLogViewModel(this._service);

  final PharmacyService _service;
  StreamSubscription<List<AuditLog>>? _sub;

  List<AuditLog> _items = const [];
  String _query = '';
  bool _isReady = false;
  Object? _error;

  List<AuditLog> get items => _items;
  String get query => _query;
  bool get isReady => _isReady;
  Object? get streamError => _error;

  List<AuditLog> get filteredItems {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _items;
    return _items.where((item) {
      return item.actionLabel.toLowerCase().contains(q) ||
          item.entityName.toLowerCase().contains(q) ||
          item.details.toLowerCase().contains(q) ||
          item.userEmail.toLowerCase().contains(q);
    }).toList(growable: false);
  }

  void start() {
    _sub ??= _service.watchAuditLogs().listen(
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

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
