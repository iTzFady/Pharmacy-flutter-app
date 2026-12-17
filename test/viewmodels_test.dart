import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/models/sold_medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/viewmodels/inventory_view_model.dart';
import 'package:pharmacy/viewmodels/reports_view_model.dart';

class _FakePharmacyService extends PharmacyService {
  _FakePharmacyService({required this.medicines});
  final List<Medicine> medicines;

  @override
  Stream<MedicinesSnapshot> watchMedicinesSnapshot() {
    return Stream.value(MedicinesSnapshot(items: medicines));
  }

  @override
  Stream<List<Medicine>> watchMedicines() => Stream.value(medicines);

  @override
  Stream<List<SoldMedicine>> watchSoldMedicines() {
    return Stream.value(const <SoldMedicine>[]);
  }
}

void main() {
  final items = [
    const Medicine(
      id: 'a',
      name: 'Beta',
      api: 'Paracetamol',
      entryDate: '01/01/2026',
      expiryDate: '01/03/2027',
      quantity: 10,
      code: 2,
      sold: 9,
      price: 20,
      category: 'مسكنات',
    ),
    const Medicine(
      id: 'b',
      name: 'Alpha',
      api: 'Amoxicillin',
      entryDate: '01/01/2026',
      expiryDate: '01/01/2028',
      quantity: 20,
      code: 1,
      sold: 0,
      price: 50,
      category: 'مضادات حيوية',
    ),
    const Medicine(
      id: 'c',
      name: 'Gamma',
      api: 'Omeprazole',
      entryDate: '01/01/2026',
      expiryDate: '01/01/2025',
      quantity: 5,
      code: 3,
      sold: 5,
      price: 30,
      category: 'الجهاز الهضمي',
    ),
  ];

  test('InventoryViewModel filters, sorts, and computes reorder list', () async {
    final vm = InventoryViewModel(_FakePharmacyService(medicines: items));
    vm.start();
    await Future<void>.delayed(Duration.zero);

    expect(vm.filteredMedicines.map((m) => m.name), ['Alpha', 'Beta', 'Gamma']);

    vm.setQuery('barcode-not-found');
    expect(vm.filteredMedicines, isEmpty);
    vm.clearQuery();

    vm.setStatusFilter(InventoryStatusFilter.lowStock);
    expect(vm.filteredMedicines.map((m) => m.name), ['Beta']);
    vm.setStatusFilter(InventoryStatusFilter.outOfStock);
    expect(vm.filteredMedicines.map((m) => m.name), ['Gamma']);
    vm.setStatusFilter(InventoryStatusFilter.expired);
    expect(vm.filteredMedicines.map((m) => m.name), ['Gamma']);

    vm.setStatusFilter(InventoryStatusFilter.all);
    vm.setCategory('مضادات حيوية');
    expect(vm.filteredMedicines.map((m) => m.name), ['Alpha']);
    vm.setCategory('');

    vm.setSort(InventorySort.priceHighest);
    expect(vm.filteredMedicines.map((m) => m.name), ['Alpha', 'Gamma', 'Beta']);
    vm.setSort(InventorySort.remainingLowest);
    expect(vm.filteredMedicines.first.name, 'Gamma');

    expect(vm.categories, containsAll(['مسكنات', 'مضادات حيوية', 'الجهاز الهضمي']));
    expect(vm.reorderItems.map((m) => m.name), containsAll(['Beta', 'Gamma']));
    vm.dispose();
  });

  test('ReportsViewModel computes sales totals and reorder suggestions', () async {
    final vm = ReportsViewModel(_FakePharmacyService(medicines: items));
    vm.setPeriod(ReportPeriod.all);
    vm.start();
    await Future<void>.delayed(Duration.zero);
    expect(vm.totalRevenue, 0);
    expect(vm.reorderItems.map((m) => m.name), containsAll(['Beta', 'Gamma']));
    expect(vm.suggestedOrderQuantity(items[0]), greaterThan(0));
    vm.dispose();
  });
}
