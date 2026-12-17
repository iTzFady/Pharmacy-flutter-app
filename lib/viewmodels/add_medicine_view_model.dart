import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/viewmodels/base_view_model.dart';

class AddMedicineViewModel extends BaseViewModel {
  AddMedicineViewModel(this._service, {this.original});

  final PharmacyService _service;
  final Medicine? original;

  bool get isEditing => original != null;

  Future<String?> save(Medicine medicine) async {
    try {
      setLoading(true);
      setError(null);
      if (isEditing) {
        await _service.updateMedicine(medicine);
      } else {
        await _service.addMedicine(medicine);
      }
      return null;
    } catch (_) {
      const message = 'حدث خطأ أثناء الحفظ. حاول مرة أخرى.';
      setError(message);
      return message;
    } finally {
      setLoading(false);
    }
  }
}
