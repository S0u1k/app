import 'package:flutter_test/flutter_test.dart';
import 'package:fuelflow_glass/models/fuel_data.dart';

void main() {
  test('Kolkata example matches FuelFlow precision', () {
    final res = calculateRideTotals(
      distance: 50,
      mileage: 45,
      price: 113.51,
      distanceUnit: 'km',
      fuelType: 'petrol',
      currency: 'INR',
    )!;
    expect(res.totalCost, 126.12);
    expect(res.fuelNeeded, closeTo(50 / 45, 1e-9));
    expect(res.costPerDistance, closeTo(126.12 / 50, 1e-9));
    expect(res.fuelPercent, 100);
  });

  test('Round trip uses total distance once plus one set of extras', () {
    final res = calculateRideTotals(
      distance: 100,
      mileage: 45,
      price: 113.51,
      additionalCost: 28.01,
      passengers: 2,
      distanceUnit: 'km',
      fuelType: 'petrol',
      currency: 'INR',
    )!;
    expect(res.fuelCost, 252.24);
    expect(res.totalCost, 280.25);
    expect(res.perPersonCost, 140.13);
    expect(res.fuelPercent, 90);
  });

  test('Driver pays fuel and only passengers split extra costs', () {
    final res = calculateRideTotals(
      distance: 50,
      mileage: 45,
      price: 113.51,
      additionalCost: 19.5,
      passengers: 4,
      splitMode: 'driver_pays',
      distanceUnit: 'km',
      fuelType: 'petrol',
      currency: 'INR',
    )!;
    expect(res.perPersonCost, 6.5);
    expect(res.driverPays, isTrue);
  });

  test('Switching display units preserves exact per-litre cost', () {
    final u = unitSpecFor(distanceUnit: 'miles', fuelType: 'petrol', currency: 'INR');
    expect(u.mileage, 'MPG');
    expect(u.rate, 'L');
    final res = calculateRideTotals(
      distance: 50 / kmPerMile,
      mileage: 45 * litresPerGallon / kmPerMile,
      price: 113.51,
      distanceUnit: 'miles',
      fuelType: 'petrol',
      currency: 'INR',
    )!;
    expect(res.totalCost, 126.12);
  });

  test('US gallon is billed once in either distance system', () {
    final mi = calculateRideTotals(
      distance: 60,
      mileage: 30,
      price: 4.57,
      distanceUnit: 'miles',
      fuelType: 'diesel',
      currency: 'USD',
    )!;
    final km = calculateRideTotals(
      distance: 60 * kmPerMile,
      mileage: 30 * kmPerMile / litresPerGallon,
      price: 4.57,
      distanceUnit: 'km',
      fuelType: 'diesel',
      currency: 'USD',
    )!;
    expect(mi.totalCost, 9.14);
    expect(km.totalCost, 9.14);
  });

  test('EV and CNG skip gallon conversion', () {
    for (final entry in [('ev', 'kWh'), ('cng', 'kg')]) {
      final u = unitSpecFor(distanceUnit: 'miles', fuelType: entry.$1, currency: 'USD');
      expect(u.rate, entry.$2);
      final res = calculateRideTotals(
        distance: 60,
        mileage: 6,
        price: 0.35,
        distanceUnit: 'miles',
        fuelType: entry.$1,
        currency: 'USD',
      )!;
      expect(res.totalCost, 3.5);
    }
  });

  test('Invalid inputs return null safely', () {
    expect(
      calculateRideTotals(distance: 0, mileage: 45, price: 113.51, distanceUnit: 'km', fuelType: 'petrol', currency: 'INR'),
      isNull,
    );
    expect(
      calculateRideTotals(distance: 50, mileage: -5, price: 113.51, distanceUnit: 'km', fuelType: 'petrol', currency: 'INR'),
      isNull,
    );
    expect(
      calculateRideTotals(distance: 50, mileage: 45, price: 113.51, passengers: 21, distanceUnit: 'km', fuelType: 'petrol', currency: 'INR'),
      isNull,
    );
  });

  test('PIN lookup resolves Indian regions accurately', () {
    expect(findRegionByQuery('700001')?.name, 'Kolkata');
    expect(findRegionByQuery('560001')?.name, 'Bengaluru');
    expect(findRegionByQuery('400001')?.name, 'Mumbai');
    expect(findRegionByQuery('110001')?.name, 'Delhi NCR');
  });

  test('Currency formatting uses Indian grouping cleanly', () {
    expect(formatMoney(123456.78, 'INR'), '₹1,23,456.78');
    expect(formatMoney(9.5, 'USD'), r'$9.50');
  });
}
