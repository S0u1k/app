// Distance and economy share a unit system. The pump's billing unit is independent.
export const KM_PER_MILE = 1.609344;
export const LITRES_PER_GALLON = 3.785411784;
export const fuelNames = { petrol: 'Regular petrol', speed: 'Premium petrol', diesel: 'Diesel', cng: 'CNG', ev: 'EV charging' };

export function units({ distanceUnit, fuelType, currency }) {
  const miles = distanceUnit === 'miles';
  const special = fuelType === 'ev' ? 'kWh' : fuelType === 'cng' ? 'kg' : null;
  const distance = miles ? 'mi' : 'km';
  const consumption = special || (miles ? 'gal' : 'L');
  const rate = special || (currency === 'USD' ? 'gal' : 'L');
  return {
    distance, rate, consumption,
    mileage: miles && !special ? 'MPG (US)' : `${distance}/${consumption}`,
    distanceFactor: miles ? 1 / KM_PER_MILE : 1,
    mileageFactor: miles ? (special ? 1 : LITRES_PER_GALLON) / KM_PER_MILE : 1
  };
}

export function rideTotals({ distance, mileage, price, additionalCost = 0, passengers = 1, splitMode, ...settings }) {
  if (![distance, mileage, price, additionalCost].every(Number.isFinite) ||
      distance <= 0 || mileage <= 0 || price <= 0 || additionalCost < 0 ||
      !Number.isInteger(passengers) || passengers < 1 || passengers > 20) return null;
  const u = units(settings);
  // Saved distance includes both legs; round trip is applied only at input.
  let fuelNeeded = distance / mileage;
  if (u.consumption !== u.rate) {
    fuelNeeded *= u.rate === 'L' ? LITRES_PER_GALLON : 1 / LITRES_PER_GALLON;
  }
  const fuelCents = Math.round((fuelNeeded * price + Number.EPSILON) * 100);
  const extraCents = Math.round((additionalCost + Number.EPSILON) * 100);
  const totalCents = fuelCents + extraCents;
  if (!Number.isSafeInteger(totalCents) || !Number.isFinite(totalCents / distance)) return null;
  const driverPays = passengers > 1 && splitMode === 'driver_pays';
  const share = driverPays ? extraCents / (passengers - 1) : totalCents / passengers;
  return {
    fuelNeeded, fuelCost: fuelCents / 100, totalCost: totalCents / 100,
    perPersonCost: Math.round(share) / 100, driverPays,
    costPerDistance: totalCents / (100 * distance),
    fuelPercent: totalCents ? Math.round(100 * fuelCents / totalCents) : 0
  };
}

export function distanceTotal(rides, distanceUnit) {
  const km = rides.reduce((sum, r) => sum + Number(r.distance) / units(r).distanceFactor, 0);
  return km * units({ distanceUnit }).distanceFactor;
}

export function dayKey(date = new Date()) {
  const pad = value => String(value).padStart(2, '0');
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
}

export function priceSeries(snapshots, days, now = new Date()) {
  const start = new Date(now);
  start.setDate(start.getDate() - days + 1);
  const first = dayKey(start);
  const last = dayKey(now);
  return snapshots.filter(s => s.date >= first && s.date <= last && Number.isFinite(s.price) && s.price > 0)
    .sort((a, b) => a.date.localeCompare(b.date));
}
