import 'package:flutter_test/flutter_test.dart';
import 'package:finalproject/services/bill_calculator_service.dart';

/// Pins the slab edges of [BillCalculatorService].
///
/// The two scenario tests in billing_validation_test.dart both land in the
/// 351–650 slab. These walk every edge, because that is where a progressive
/// tariff breaks: one kWh over 100 cancels the first two slabs, and one kWh
/// over 650 re-prices the whole reading.
void main() {
  double energy(double kwh) =>
      BillCalculatorService.calculateBill(kwh)['energy_cost'] as double;
  double service(double kwh) =>
      BillCalculatorService.calculateBill(kwh)['customer_service'] as double;

  group('energy cost at slab edges', () {
    final cases = <double, double>{
      0: 0,
      50: 34.00, // 50 × 0.68
      51: 34.78, // + 1 × 0.78
      100: 73.00, // 50 × 0.68 + 50 × 0.78
      101: 95.95, // over 100: all of it at 0.95
      200: 190.00,
      201: 191.55, // 200 × 0.95 + 1 × 1.55
      350: 422.50, // 200 × 0.95 + 150 × 1.55
      351: 424.45, // + 1 × 1.95
      650: 1007.50, // + 300 × 1.95
      651: 1367.10, // over 650: all of it at 2.10
      1000: 2100.00,
      1001: 2232.23, // over 1000: all of it at 2.23
    };
    cases.forEach((kwh, expected) {
      test('${kwh.toInt()} kWh → $expected EGP', () {
        expect(energy(kwh), closeTo(expected, 0.005));
      });
    });

    test('a negative reading costs nothing', () {
      expect(energy(-5), 0);
    });
  });

  group('customer service fee', () {
    test('steps up after 200 and after 650 kWh', () {
      expect(service(200), 10.0);
      expect(service(201), 15.0);
      expect(service(650), 15.0);
      expect(service(651), 20.0);
    });
  });

  group('final payable', () {
    test('an empty month still pays the fixed fees, rounded up', () {
      // 0 energy + 10 service + 10 cleanliness + 0.01 stamp = 20.01 → 21.
      final bill = BillCalculatorService.calculateBill(0);
      expect(bill['subtotal'], closeTo(20.01, 0.001));
      expect(bill['final_payable'], 21);
    });

    test('previous balance and installments add, deductions subtract', () {
      final bill = BillCalculatorService.calculateBill(
        200,
        previousBalance: 50,
        installments: 25,
        deductions: 5.01,
      );
      // 190 + 10 + 10 + 0.01 + 50 + 25 − 5.01 = 280.00 exactly → 280.
      expect(bill['total_with_adjustments'], closeTo(280.00, 0.001));
      expect(bill['final_payable'], 280);
    });
  });
}
