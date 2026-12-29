import test from 'node:test';
import assert from 'node:assert/strict';
import { units, rideTotals, distanceTotal, priceSeries, dayKey, KM_PER_MILE, LITRES_PER_GALLON } from '../trip.js';
import { regions } from '../regions.js';

const trip = { distance: 50, mileage: 45, price: regions.KOLKATA.petrol, currency: 'INR', fuelType: 'petrol' };

test('Kolkata example, including the per-kilometre cost', () => {
  const result = rideTotals(trip);
  assert.equal(result.totalCost, 126.12);
  assert.equal(result.fuelNeeded, 50 / 45);
  assert.equal(result.costPerDistance, 126.12 / 50);
  assert.equal(result.fuelPercent, 100);
});

test('round trip uses total distance once, plus one set of extras', () => {
  const result = rideTotals({ ...trip, roundTrip: true, distance: 100, passengers: 2, additionalCost: 28.01 });
  assert.equal(result.fuelCost, 252.24);
  assert.equal(result.totalCost, 280.25);
  assert.equal(result.perPersonCost, 140.13);
  assert.equal(result.fuelPercent, 90);
});

test('driver covers fuel and only passengers split extra costs', () => {
  const split = { ...trip, splitMode: 'driver_pays', additionalCost: 19.5 };
  assert.equal(rideTotals({ ...split, passengers: 4 }).perPersonCost, 6.5);
  assert.equal(rideTotals(split).perPersonCost, 145.62);
});

test('switching display units does not alter costs at a per-litre pump', () => {
  const u = units({ ...trip, distanceUnit: 'miles' });
  assert.equal(u.mileage, 'MPG (US)');
  assert.equal(u.rate, 'L');
  const converted = rideTotals({ ...trip, distanceUnit: 'miles', distance: 50 / KM_PER_MILE, mileage: 45 * LITRES_PER_GALLON / KM_PER_MILE });
  assert.equal(converted.totalCost, rideTotals(trip).totalCost);
});

test('a US gallon is billed once in either distance system', () => {
  const us = { currency: 'USD', fuelType: 'diesel', price: 4.57 };
  assert.equal(rideTotals({ ...us, distanceUnit: 'miles', distance: 60, mileage: 30 }).totalCost, 9.14);
  assert.equal(rideTotals({ ...us, distance: 60 * KM_PER_MILE, mileage: 30 * KM_PER_MILE / LITRES_PER_GALLON }).totalCost, 9.14);
});

test('electricity and CNG do not use a gallon conversion', () => {
  for (const [fuelType, unit] of [['ev', 'kWh'], ['cng', 'kg']]) {
    const sample = { ...trip, currency: 'USD', fuelType, distanceUnit: 'miles', distance: 60, mileage: 6, price: 0.35 };
    assert.equal(units(sample).mileage, `mi/${unit}`);
    assert.equal(units(sample).rate, unit);
    assert.equal(rideTotals(sample).totalCost, 3.5);
  }
});

test('empty, negative or out-of-range inputs cannot create invalid receipts', () => {
  for (const invalid of [{ price: 0 }, { distance: NaN }, { mileage: -3 }, { passengers: 21 }, { additionalCost: -1 }, { passengers: 1.2 }, { price: Infinity }, { distance: 1e300 }]) {
    assert.equal(rideTotals({ ...trip, ...invalid }), null);
  }
});

test('distance stats accept old metric rides and new miles in the same history', () => {
  const rows = [{ distance: KM_PER_MILE }, { distanceUnit: 'miles', distance: 1 }];
  assert.equal(distanceTotal(rows, 'miles'), 2);
  assert.equal(distanceTotal(rows, 'km'), KM_PER_MILE * 2);
});

test('trend windows use local days, reject future points and preserve gaps', () => {
  const today = new Date(2027, 0, 3, 0, 30);
  assert.equal(dayKey(today), '2027-01-03');
  const dates = ['2027-01-04', '2027-01-03', '2026-12-28', '2026-12-27', '2026-12-04', '2026-09-01'];
  const rows = dates.map(date => ({ date, price: 111 }));
  assert.deepEqual(priceSeries(rows, 7, today).map(row => row.date), ['2026-12-28', '2027-01-03']);
  assert.equal(priceSeries(rows, 30, today).length, 3);
  assert.equal(priceSeries(rows, 90, today).length, 4);
});
