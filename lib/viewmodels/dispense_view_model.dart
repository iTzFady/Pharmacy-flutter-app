import 'package:intl/intl.dart';
import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/viewmodels/base_view_model.dart';

class DispenseViewModel extends BaseViewModel {
  DispenseViewModel(this._service, this.medicine);

  final PharmacyService _service;
  final Medicine medicine;

  int _quantity = 1;
  int get quantity => _quantity;

  void setQuantity(int value) {
    _quantity = value < 1 ? 1 : value;
    notifyListeners();
  }

  void increment() => setQuantity(_quantity + 1);
  void decrement() => setQuantity(_quantity - 1);

  Future<String?> submit({required String patientName}) async {
    try {
      setLoading(true);
      setError(null);
      await _service.dispenseMedicine(
        medicine: medicine,
        patientName: patientName.trim(),
        quantity: _quantity,
        date: DateFormat('dd/MM/yyyy').format(DateTime.now()),
      );
      return null;
    } catch (e) {
      final message = e is StateError
          ? e.message
          : e is ArgumentError
              ? (e.message?.toString() ?? 'بيانات الصرف غير صالحة.')
              : 'حدث خطأ أثناء الصرف. حاول مرة أخرى.';
      setError(message);
      return message;
    } finally {
      setLoading(false);
    }
  }
}
