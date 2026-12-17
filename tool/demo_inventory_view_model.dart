import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/viewmodels/inventory_view_model.dart';

/// Static inventory used only by the screenshot generator.
class DemoInventoryViewModel extends InventoryViewModel {
  DemoInventoryViewModel() : super(PharmacyService());

  static const List<Medicine> _items = [
    Medicine(
      id: 'demo-1',
      name: 'أموكسيسيلين ٥٠٠',
      api: 'Amoxicillin',
      entryDate: '01/10/2026',
      expiryDate: '08/2027',
      quantity: 20,
      code: 1001,
      sold: 8,
      price: 35,
      cost: 27,
      category: 'مضادات حيوية',
    ),
    Medicine(
      id: 'demo-2',
      name: 'باراسيتامول ٥٠٠',
      api: 'Paracetamol',
      entryDate: '12/09/2026',
      expiryDate: '01/2027',
      quantity: 10,
      code: 1002,
      sold: 6,
      price: 28,
      cost: 21,
      category: 'مسكنات',
    ),
    Medicine(
      id: 'demo-3',
      name: 'أوميبرازول ٢٠',
      api: 'Omeprazole',
      entryDate: '04/07/2026',
      expiryDate: '10/2027',
      quantity: 30,
      code: 1003,
      sold: 30,
      price: 62,
      cost: 48,
      category: 'الجهاز الهضمي',
    ),
    Medicine(
      id: 'demo-4',
      name: 'ميتفورمين ٨٥٠',
      api: 'Metformin',
      entryDate: '18/08/2026',
      expiryDate: '11/2027',
      quantity: 26,
      code: 1004,
      sold: 6,
      price: 40,
      cost: 30,
      category: 'السكري',
    ),
    Medicine(
      id: 'demo-5',
      name: 'أملوديبين ٥',
      api: 'Amlodipine',
      entryDate: '21/06/2026',
      expiryDate: '06/2027',
      quantity: 15,
      code: 1005,
      sold: 12,
      price: 42,
      cost: 32,
      category: 'ضغط الدم',
    ),
    Medicine(
      id: 'demo-6',
      name: 'سيتيريزين ١٠',
      api: 'Cetirizine',
      entryDate: '02/11/2026',
      expiryDate: '09/2027',
      quantity: 24,
      code: 1006,
      sold: 6,
      price: 27,
      cost: 20,
      category: 'الحساسية',
    ),
    Medicine(
      id: 'demo-7',
      name: 'كونجستال',
      api: 'Paracetamol + Pseudoephedrine',
      entryDate: '09/05/2026',
      expiryDate: '12/2027',
      quantity: 18,
      code: 1007,
      sold: 18,
      price: 26,
      cost: 19,
      category: 'نزلات البرد',
    ),
    Medicine(
      id: 'demo-8',
      name: 'فولتارين ٥٠',
      api: 'Diclofenac Sodium',
      entryDate: '16/10/2026',
      expiryDate: '07/2027',
      quantity: 12,
      code: 1008,
      sold: 5,
      price: 55,
      cost: 43,
      category: 'مسكنات',
    ),
    Medicine(
      id: 'demo-9',
      name: 'لوسك ٢٠',
      api: 'Omeprazole',
      entryDate: '08/08/2026',
      expiryDate: '03/2027',
      quantity: 9,
      code: 1009,
      sold: 7,
      price: 62,
      cost: 48,
      category: 'الجهاز الهضمي',
    ),
    Medicine(
      id: 'demo-10',
      name: 'أوجمنتين ١ جم',
      api: 'Amoxicillin + Clavulanic Acid',
      entryDate: '19/09/2026',
      expiryDate: '05/2027',
      quantity: 14,
      code: 1010,
      sold: 5,
      price: 125,
      cost: 98,
      category: 'مضادات حيوية',
    ),
  ];

  String _query = '';

  @override
  List<Medicine> get medicines => _items;

  @override
  bool get isReady => true;

  @override
  Object? get streamError => null;

  @override
  String get query => _query;

  @override
  List<Medicine> get filteredMedicines {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _items;
    return _items.where((item) {
      return item.name.toLowerCase().contains(q) ||
          item.api.toLowerCase().contains(q) ||
          item.code.toString().contains(q);
    }).toList();
  }

  @override
  int get availableCount => _items.where((item) => !item.isOutOfStock).length;

  @override
  int get attentionCount => _items
      .where((item) => !item.isOutOfStock && (item.isLowStock || item.isExpiringSoon || item.isExpired))
      .length;

  @override
  int get outOfStockCount => _items.where((item) => item.isOutOfStock).length;

  @override
  void start() {
    // Demo data is always ready.
  }

  @override
  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    notifyListeners();
  }

  @override
  void clearQuery() => setQuery('');

  @override
  Future<void> deleteMedicine(String id) async {
    // Demo data is read-only.
  }
}
