import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/models/medicine.dart';

void main() {
  test('Medicine computes remaining and expiry flags', () {
    final medicine = Medicine(
      id: '1',
      name: 'Panadol',
      api: 'Paracetamol',
      entryDate: '01/01/2026',
      expiryDate: '01/01/2027',
      quantity: 10,
      code: 101,
      sold: 3,
    );

    expect(medicine.remaining, 7);
    expect(medicine.isOutOfStock, false);
    expect(medicine.isExpired, false);
  });

  test('Medicine parses stored map safely', () {
    final medicine = Medicine.fromMap({
      'Name': 'Test',
      'API': 'API',
      'Date': '01/01/2026',
      'Expiration Date': '01/02/2026',
      'Quantity': '5',
      'Code': '9',
      'Sold': 2,
    });

    expect(medicine.name, 'Test');
    expect(medicine.quantity, 5);
    expect(medicine.code, 9);
    expect(medicine.remaining, 3);
  });
}
