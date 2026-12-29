import { symbols, regions } from './regions.js';
import { dayKey, fuelNames, units } from './trip.js';
import { ui, node, icon, action } from './interface.js';
import { read, store, notify, money, formatDate, haptic } from './preferences.js';

const fuels = Object.keys(fuelNames);
const aliases = { 'NEW DELHI': 'DELHI', 'DELHI NCR': 'DELHI', BENGALURU: 'BANGALORE', LONDON: 'UK_AVG', GURUGRAM: 'GURGAON' };
const pins = { 70: 'KOLKATA', 71: 'KOLKATA', 72: 'KOLKATA', 73: 'KOLKATA', 74: 'KOLKATA', 11: 'DELHI', 40: 'MUMBAI', 56: 'BANGALORE', 60: 'CHENNAI', 50: 'HYDERABAD', 38: 'AHMEDABAD' };

function regionKey(city) {
  const key = city.toUpperCase();
  if (/^\d{6}$/.test(city)) return pins[city.slice(0, 2)];
  return aliases[key] || (Object.hasOwn(regions, key) ? key : Object.keys(regions).find(k => regions[k].name.toUpperCase() === key));
}

function locationFor(city, currency, state = '') {
  const region = regionKey(city);
  const data = regions[region];
  const name = /^\d{6}$/.test(city) ? city : data?.name || city;
  return { city: name, state: data?.state || state, region, currency: currency || data?.currency || 'INR' };
}

export function initialLocation() {
  const old = read('user_location', {});
  const city = typeof old.city === 'string' && old.city.trim() || 'Kolkata';
  return locationFor(city, symbols[old.currency] ? old.currency : null, old.state);
}

async function requestJSON(url, signal) {
  const response = await fetch(url, { signal, headers: { Accept: 'application/json' } });
  if (!response.ok || !response.headers.get('content-type')?.includes('application/json')) throw new Error('Unavailable');
  return response.json();
}

export function setupRates(state, onChange) {
  let overrides = read('custom_rates', {});
  const cached = read('cached_rates', {});
  const snapshots = read('price_snapshots', {});
  let stations = read('station_rates', []);
  let source, pending;
  const cityKey = () => state.city.toUpperCase();
  const regionalCurrency = () => regions[state.region]?.currency || cached[cityKey()]?.currency || 'INR';
  function legacyKey(table) {
    const key = cityKey();
    if (table[key] || !state.region || /^\d{6}$/.test(key)) return key;
    return [state.region, ...Object.keys(aliases)].find(name => table[name] && regionKey(name) === state.region) || key;
  }
  const rateKey = () => regionalCurrency() === state.currency ? legacyKey(overrides) : `${cityKey()}:${state.currency}`;
  function reference(fuel) {
    if (regionalCurrency() !== state.currency) return null;
    const data = regions[state.region] || cached[cityKey()];
    return Number(data?.[fuel]) > 0 ? Number(data[fuel]) : null;
  }
  function observations() {
    const rows = snapshots[legacyKey(snapshots)];
    return Array.isArray(rows) ? rows.filter(row => row.fuelType === state.fuelType && (row.currency || regionalCurrency()) === state.currency) : [];
  }
  function record(price, explicit = true) {
    if (!(price > 0)) return;
    const key = legacyKey(snapshots);
    const date = dayKey();
    const rows = Array.isArray(snapshots[key]) ? snapshots[key] : [];
    const previous = observations().find(row => row.date === date);
    if (previous && (!explicit || previous.price === price)) return;
    const entry = { date, price, currency: state.currency, fuelType: state.fuelType };
    snapshots[key] = [...rows.filter(row => row !== previous), entry];
    store('price_snapshots', snapshots, true);
  }
  function describe(text, editable = false) {
    source = text;
    const price = ui.petrolPriceInput.valueAsNumber;
    ui.priceStatusText.textContent = `${price > 0 ? text : 'Enter a price'} · ${state.city}`;
    ui.saveCustomRateBtn.hidden = !editable || !ui.petrolPriceInput.validity.valid;
  }
  function applyRate({ saved = false } = {}) {
    const custom = Number(overrides[rateKey()]?.[state.fuelType]);
    const price = custom > 0 ? custom : reference(state.fuelType);
    ui.petrolPriceInput.value = price ? price.toFixed(2) : '';
    ui.tickerLocationName.textContent = state.city;
    ui.locationBtn.title = `Change fuel location · ${state.city}`;
    const estimate = state.region ? 'Regional estimate' : 'Cached estimate';
    describe(custom > 0 ? 'Saved rate' : price ? estimate : 'No local rate');
    record(price, saved);
    onChange();
  }
  function saveRates(value) {
    const updated = { ...overrides, [rateKey()]: value };
    if (!value) delete updated[rateKey()];
    if (!store('custom_rates', updated)) return;
    overrides = updated;
    ui.fuelRatesModal.close();
    applyRate({ saved: true });
    haptic(10);
    notify(value ? 'Fuel rates saved on this device.' : 'Saved overrides cleared.');
  }
  const fields = Object.fromEntries(fuels.map(fuel => [fuel, `rate${fuel[0].toUpperCase()}${fuel.slice(1)}`]));
  ui.openRatesModalBtn.onclick = () => {
    ui.ratesModalLocation.textContent = `${state.city} · ${state.currency}. Leave a field blank to use the regional estimate, if available.`;
    for (const [fuel, id] of Object.entries(fields)) {
      ui[id].value = overrides[rateKey()]?.[fuel] ?? '';
      ui[id].placeholder = reference(fuel)?.toFixed(2) || 'No estimate';
      ui[`${id}Suffix`].textContent = `${symbols[state.currency]}/${units({ ...state, fuelType: fuel }).rate}`;
    }
    ui.resetDefaultRatesBtn.disabled = !overrides[rateKey()];
    ui.fuelRatesModal.showModal();
  };
  ui.fuelRatesForm.onsubmit = event => {
    event.preventDefault();
    const saved = {};
    for (const [fuel, id] of Object.entries(fields)) if (ui[id].value) saved[fuel] = ui[id].valueAsNumber;
    saveRates(Object.keys(saved).length ? saved : null);
  };
  ui.resetDefaultRatesBtn.onclick = () => {
    if (confirm(`Clear your saved ${state.currency} rates for ${state.city}?`)) saveRates(null);
  };
  ui.petrolPriceInput.oninput = () => describe('Your rate', true);
  ui.saveCustomRateBtn.onclick = () => {
    if (ui.petrolPriceInput.reportValidity()) saveRates({ ...overrides[rateKey()], [state.fuelType]: ui.petrolPriceInput.valueAsNumber });
  };
  ui.aboutPriceBtn.onclick = () => {
    const price = ui.petrolPriceInput.valueAsNumber;
    ui.modalSource.textContent = source;
    ui.modalLocation.textContent = /^\d{6}$/.test(state.city) && state.region ? `${state.city} · ${regions[state.region].name} region` : state.city;
    ui.modalFuelVariant.textContent = fuelNames[state.fuelType];
    ui.modalTimestamp.textContent = source === 'Regional estimate' ? 'September 2026' : '—';
    ui.modalDataStatus.textContent = price > 0 ? `${money(price, state.currency)}/${units(state).rate}` : 'Not entered';
    ui.aboutPriceModal.showModal();
  };
  ui.closeAboutModalDoneBtn.onclick = () => ui.aboutPriceModal.close();

  function stopLookup() {
    pending?.abort();
    pending = null;
    ui.gpsLocateBtn.disabled = ui.ipLocateBtn.disabled = !navigator.onLine;
    ui.fetchLocationBtn.disabled = false;
    ui.locationFeedback.textContent = '';
  }
  function openLocation() {
    stopLookup();
    const preset = Array.from(ui.countryCitySelect.options).some(o => o.value === state.region) && !/^\d{6}$/.test(state.city);
    ui.countryCitySelect.value = preset ? state.region : '';
    ui.customLocationInput.value = preset ? '' : state.city;
    ui.currencySelect.value = state.currency;
    ui.detectedLocationText.textContent = `Currently ${state.city} · ${state.currency}. Choose a region or enter your own location.`;
    ui.locationModal.showModal();
  }
  ui.locationBtn.onclick = ui.refreshStationsBtn.onclick = openLocation;
  ui.locationModal.onclose = stopLookup;
  ui.countryCitySelect.onchange = () => {
    stopLookup();
    ui.customLocationInput.value = '';
    ui.currencySelect.value = regions[ui.countryCitySelect.value].currency;
  };
  ui.customLocationInput.oninput = () => {
    stopLookup();
    const key = regionKey(ui.customLocationInput.value.trim() || ui.countryCitySelect.value);
    if (key) ui.currencySelect.value = regions[key].currency;
  };
  ui.currencySelect.onchange = () => {
    stopLookup();
    ui.locationFeedback.textContent = 'Currency changes do not convert prices. Re-enter extra costs in the new currency.';
  };
  async function locate(gps) {
    stopLookup();
    const controller = pending = new AbortController();
    const { signal } = controller;
    ui.locationFeedback.textContent = 'Finding your city…';
    ui.gpsLocateBtn.disabled = ui.ipLocateBtn.disabled = ui.fetchLocationBtn.disabled = true;
    const timer = setTimeout(() => controller.abort(), 14000);
    try {
      let city, country;
      if (gps) {
        const { coords } = await new Promise((resolve, reject) => navigator.geolocation.getCurrentPosition(resolve, reject, { timeout: 9000, maximumAge: 60000 }));
        if (signal.aborted) throw new Error('Cancelled');
        const { address } = await requestJSON(`https://nominatim.openstreetmap.org/reverse?format=json&zoom=10&lat=${coords.latitude.toFixed(3)}&lon=${coords.longitude.toFixed(3)}`, signal);
        city = address.city || address.town || address.village || address.county;
        country = address.country_code;
      } else {
        const result = await requestJSON('https://freeipapi.com/api/json', signal);
        city = result.cityName;
        country = result.countryCode;
      }
      if (!city || pending !== controller) throw new Error('No location');
      ui.customLocationInput.value = city;
      const local = { in: 'INR', us: 'USD', gb: 'GBP', ae: 'AED', fr: 'EUR', de: 'EUR' };
      ui.currencySelect.value = regions[regionKey(city)]?.currency || local[country?.toLowerCase()] || state.currency;
      ui.locationFeedback.textContent = `Found ${city} via ${gps ? 'GPS' : 'IP'}. Check the currency, then apply.`;
    } catch {
      if (pending === controller) ui.locationFeedback.textContent = 'Could not find your city. Choose a region or enter your city manually.';
    } finally {
      clearTimeout(timer);
      if (pending === controller) {
        ui.gpsLocateBtn.disabled = ui.ipLocateBtn.disabled = !navigator.onLine;
        ui.fetchLocationBtn.disabled = false;
        pending = null;
      }
    }
  }
  ui.gpsLocateBtn.onclick = () => locate(true);
  ui.ipLocateBtn.onclick = () => locate(false);
  ui.locationForm.onsubmit = async event => {
    event.preventDefault();
    const query = ui.customLocationInput.value.trim() || ui.countryCitySelect.value;
    if (!query || (/^\d+$/.test(query) && !/^\d{6}$/.test(query))) {
      ui.locationFeedback.textContent = 'Choose a region, enter a city or use a six-digit PIN.';
      return;
    }
    const next = locationFor(query, ui.currencySelect.value);
    const key = next.city.toUpperCase();
    if (!next.region && navigator.onLine && !cached[key] && next.currency === 'INR') {
      const controller = pending = new AbortController();
      const timer = setTimeout(() => controller.abort(), 4500);
      ui.fetchLocationBtn.disabled = true;
      ui.locationFeedback.textContent = 'Checking for a regional estimate…';
      try {
        const data = await requestJSON(`/api/fuel-price?city=${encodeURIComponent(next.city)}`, controller.signal);
        if (pending !== controller) return;
        if (data.location?.currency === next.currency && data.prices?.petrol > 0) {
          cached[key] = { ...data.prices, currency: next.currency, lastUpdated: data.fetchedAt };
          store('cached_rates', cached, true);
        }
      } catch { /* Static preview or offline visit may not serve the API. */ }
      finally { clearTimeout(timer); }
      if (pending !== controller) return;
    }
    if (next.currency !== state.currency) ui.additionalCostInput.value = '';
    if (next.city !== state.city || next.currency !== state.currency) ui.stationForm.reset();
    Object.assign(state, next);
    ui.locationModal.close();
    const persisted = store('user_location', next);
    applyRate();
    haptic(8);
    if (persisted) notify(ui.petrolPriceInput.value ? `Location set to ${state.city}.` : 'No regional estimate. Enter a fuel price to calculate.');
  };

  function saveStations(list) {
    if (!store('station_rates', list)) return false;
    stations = list;
    renderStations();
    return true;
  }
  ui.stationForm.onsubmit = event => {
    event.preventDefault();
    const name = ui.pumpName.value.trim();
    if (!name) return ui.pumpName.focus();
    const entry = { city: cityKey(), fuel: state.fuelType, currency: state.currency, name, price: ui.pumpPrice.valueAsNumber, date: Date.now() };
    const others = stations.filter(s => !matches(s) || s.name.toLowerCase() !== name.toLowerCase());
    if (saveStations([...others, entry])) {
      ui.stationForm.reset();
      haptic(10);
      notify('Pump price recorded on this device.');
    }
  };
  function matches(quote) {
    return quote.city === cityKey() && quote.fuel === state.fuelType && quote.currency === state.currency;
  }
  function renderStations() {
    const ev = state.fuelType === 'ev';
    const type = ev ? 'EV charging station' : state.fuelType === 'cng' ? 'CNG station' : 'petrol pump';
    const brands = state.currency === 'INR' ? ev ? ['Tata Power', 'ChargeZone', 'Statiq'] : ['IndianOil', 'Bharat Petroleum', 'HP', 'Reliance'] : [];
    ui.stationHeading.textContent = `Stations in ${state.city}`;
    ui.stationsList.replaceChildren();
    for (const brand of ['', ...brands]) {
      const link = node('a', 'station-link ripple-target');
      const query = `${brand} ${type} near ${state.city}`.trim();
      if (navigator.onLine) link.href = `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(query)}`;
      else link.setAttribute('aria-disabled', 'true');
      link.target = '_blank';
      link.rel = 'noopener noreferrer';
      link.append(icon(brand ? 'Fuel' : 'Navigation'), node('span', '', brand || `All ${type}s`), icon('ArrowUpRight'));
      ui.stationsList.append(link);
    }
    ui.stationOffline.hidden = navigator.onLine;
    const unit = units(state).rate;
    ui.stationRateHint.textContent = `${fuelNames[state.fuelType]} · ${state.city}. Add pump prices to compare them from lowest to highest.`;
    ui.pumpPriceLabel.textContent = `Price (${symbols[state.currency]}/${unit})`;
    ui.stationRates.replaceChildren();
    const sorted = stations.filter(matches).sort((a, b) => a.price - b.price);
    sorted.forEach((quote, idx) => {
      const row = node('div', 'station-quote');
      const title = node('div');
      const nameRow = node('strong', '', quote.name);
      if (idx === 0 && sorted.length > 1) nameRow.append(node('span', 'lowest-badge', 'Lowest'));
      title.append(nameRow, node('small', '', formatDate(new Date(quote.date))));
      const use = node('button', 'text-action primary-text ripple-target', `Use ${money(quote.price, state.currency)}/${unit}`);
      use.onclick = () => {
        ui.petrolPriceInput.value = quote.price.toFixed(2);
        describe(quote.name, true);
        onChange();
        haptic(10);
        location.hash = 'calculator';
      };
      const remove = action(`Remove ${quote.name}`, 'Trash2', () => {
        const previous = [...stations];
        if (saveStations(stations.filter(s => s !== quote))) {
          notify(`Removed ${quote.name}.`, false, 'Undo', () => saveStations(previous));
        }
      });
      row.append(title, use, remove);
      ui.stationRates.append(row);
    });
  }
  return {
    applyRate,
    renderStations,
    observations,
    record,
    reload() {
      overrides = read('custom_rates', {});
      stations = read('station_rates', []);
      applyRate();
    }
  };
}
