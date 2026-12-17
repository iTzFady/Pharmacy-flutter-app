import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/models/sold_medicine.dart';
import 'package:pharmacy/services/export_service.dart';

void main() {
  test('Medicine reads new inventory fields with backward compatibility', () {
    final medicine = Medicine.fromMap({
      'Name': 'Panadol Extra',
      'API': 'Paracetamol + Caffeine',
      'Date': '01/01/2026',
      'Expiration Date': '01/01/2027',
      'Quantity': 20,
      'Code': 500,
      'Sold': 4,
      'Price': 35.5,
      'Cost': '27.25',
      'Category': 'مسكنات',
      'Barcode': '123456789',
      'LowStockThreshold': 8,
      'Batches': [
        {'Id': 'b1', 'Quantity': 5, 'Expiry Date': '01/06/2027', 'Cost': 26},
      ],
    });

    expect(medicine.price, 35.5);
    expect(medicine.cost, 27.25);
    expect(medicine.category, 'مسكنات');
    expect(medicine.barcode, '123456789');
    expect(medicine.lowStockThreshold, 8);
    expect(medicine.batches, hasLength(1));
    expect(medicine.remaining, 16);
    expect(medicine.isLowStock, false);

    final legacy = Medicine.fromMap({
      'Name': 'Legacy',
      'API': 'API',
      'Date': '01/01/2026',
      'Expiration Date': '01/01/2027',
      'Quantity': 5,
      'Code': 1,
      'Sold': 4,
    });
    expect(legacy.price, 0);
    expect(legacy.lowStockThreshold, 5);
    expect(legacy.isLowStock, true);
    expect(legacy.batches, isEmpty);
  });

  test('FEFO deducts earliest expiring batches first', () {
    final medicine = Medicine(
      name: 'Test',
      api: 'API',
      entryDate: '01/01/2026',
      expiryDate: '01/01/2028',
      quantity: 18,
      code: 1,
      sold: 0,
      batches: const [
        MedicineBatch(id: 'late', quantity: 10, expiryDate: '01/01/2028', cost: 10),
        MedicineBatch(id: 'early', quantity: 3, expiryDate: '01/01/2026', cost: 10),
        MedicineBatch(id: 'mid', quantity: 5, expiryDate: '01/01/2027', cost: 10),
      ],
    );

    final after = medicine.deductFromBatchesFefo(6);
    expect(after.any((b) => b.id == 'early'), false);
    expect(after.firstWhere((b) => b.id == 'mid').quantity, 2);
    expect(after.firstWhere((b) => b.id == 'late').quantity, 10);
    expect(medicine.fefoBatches.expand((b) => [b.id]).first, 'early');
  });

  test('SoldMedicine supports priced sales and legacy patient key', () {
    final sold = SoldMedicine.fromMap({
      'Patient Name': 'Ahmed',
      'Product Name': 'Panadol',
      'API': 'Paracetamol',
      'Purchase Date': '01/01/2026',
      'Code': 101,
      'Sold': 2,
      'Unit Price': 30,
      'Unit Cost': 20,
      'Total Price': 60,
      'Total Cost': 40,
    });
    expect(sold.patientName, 'Ahmed');
    expect(sold.effectiveTotalPrice, 60);
    expect(sold.profit, 20);

    final legacy = SoldMedicine.fromMap({
      'Paitient Name': 'Old',
      'Product Name': 'Old Med',
      'API': 'API',
      'Purchase Date': '01/01/2026',
      'Code': 1,
      'Sold': 1,
    });
    expect(legacy.patientName, 'Old');
    expect(legacy.returned, false);
  });

  test('ExportService creates CSV, backup JSON, and receipt text', () {
    const medicine = Medicine(
      name: 'دواء, "خاص"',
      api: 'API',
      entryDate: '01/01/2026',
      expiryDate: '01/01/2027',
      quantity: 5,
      code: 1,
      sold: 0,
      price: 10,
    );
    final csv = ExportService.medicinesCsv([medicine]);
    expect(csv.contains('"دواء, ""خاص"""'), true);

    final backup = ExportService.backupJson(medicines: [medicine], sold: const []);
    final parsed = ExportService.parseBackupMedicines(backup);
    expect(parsed, hasLength(1));
    expect(parsed.first.name, medicine.name);

    const sold = SoldMedicine(
      id: 's1',
      medicineName: 'Panadol',
      patientName: 'Ahmed',
      api: 'Paracetamol',
      date: '01/01/2026',
      code: 1,
      quantity: 2,
      unitPrice: 30,
      totalPrice: 60,
    );
    final receipt = ExportService.receiptText(item: sold);
    expect(receipt.contains('Ahmed'), true);
    expect(receipt.contains('60.00'), true);
  });

  test('Egyptian starter catalog JSON is valid and unique', () {
    final raw = File('assets/data/egyptian_medicines.json').readAsStringSync();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = decoded['medicines'] as List;
    expect(list.length, greaterThan(40));
    final codes = <int>{};
    for (final item in list) {
      final map = item as Map<String, dynamic>;
      final medicine = Medicine.fromMap(map);
      expect(medicine.name.trim().isNotEmpty, true);
      expect(medicine.api.trim().isNotEmpty, true);
      expect(medicine.price, greaterThan(0));
      expect(codes.add(medicine.code), true, reason: 'Duplicate code ${medicine.code}');
    }
  });
}
