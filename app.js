import confetti from 'canvas-confetti';
import { defaults, symbols } from './regions.js';
import { rideTotals, units, dayKey } from './trip.js';
import { ui, node, icon, setupInterface, vehicleKind } from './interface.js';
import { money, amount, number, read, store, notify, haptic } from './preferences.js';
import { setupRates, initialLocation } from './rates.js';
import { setupJournal, setupReceipt } from './journal.js';

const GLASS_PRESETS = {
  crystal: { blur: 12, opacity: 46 },
  frosted: { blur: 22, opacity: 68 },
  ultra: { blur: 32, opacity: 80 }
};

const garage = read('garage', defaults);
const state = {
  ...initialLocation(),
  distanceUnit: read('unit_system', 'km') === 'miles' ? 'miles' : 'km',
  garage: garage.length ? garage : defaults,
  vehicle: garage[0] || defaults[0],
  fuelType: 'petrol',
  roundTrip: false,
  passengers: 1,
  km: 50,
  efficiency: Number(garage[0]?.mileage || defaults[0].mileage)
};

const journal = setupJournal(state);
const share = setupReceipt();
const rates = setupRates(state, refresh);
const tripButtons = document.querySelectorAll('[data-trip]');
const dayButtons = document.querySelectorAll('[data-days]');
const presetButtons = document.querySelectorAll('[data-glass-preset]');
const themeButtons = document.querySelectorAll('[data-theme-choice]');
const accentButtons = document.querySelectorAll('[data-accent-choice]');
let chartMode = 'prices';
let chartDays = 7;
let deferredInstallPrompt = null;

function vehicleFuel(vehicle) {
  if (/ev vehicle/i.test(vehicle.type)) return 'ev';
  if (/cng/i.test(vehicle.type)) return 'cng';
  return 'petrol';
}

function isDefaultVehicle(vehicle) {
  return defaults.some(item => item.id === vehicle.id);
}

function renderGarage() {
  const titles = { v1: 'Scooter', v2: 'Sedan', v3: 'SUV' };
  ui.vehiclePresetsList.replaceChildren();
  for (const vehicle of state.garage) {
    const button = node('div', 'vehicle ripple-target');
    button.setAttribute('role', 'button');
    button.tabIndex = 0;
    const kind = vehicleKind(vehicle);
    button.dataset.kind = kind;
    const image = node('img');
    image.src = `/${kind}.svg`;
    image.alt = '';
    image.width = 156;
    image.height = 86;
    const marker = node('span', 'vehicle-check');
    marker.append(icon('Check'));
    const spec = units({ ...state, fuelType: vehicleFuel(vehicle) });
    const label = defaults.some(item => item.id === vehicle.id && item.name === vehicle.name) ? titles[vehicle.id] : vehicle.name;
    button.append(marker, image, node('strong', '', label), node('small', '', `${number(vehicle.mileage * spec.mileageFactor)} ${spec.mileage}`));
    if (!isDefaultVehicle(vehicle) && state.garage.length > 1) {
      const del = node('button', 'vehicle-remove');
      del.type = 'button';
      del.title = `Remove ${vehicle.name}`;
      del.setAttribute('aria-label', `Remove ${vehicle.name}`);
      del.append(icon('X'));
      del.onclick = event => {
        event.stopPropagation();
        const previous = [...state.garage];
        const next = state.garage.filter(v => v !== vehicle);
        if (!store('garage', next)) return;
        state.garage = next;
        if (state.vehicle === vehicle) selectVehicle(next[0]);
        renderGarage();
        haptic(10);
        notify(`Removed ${vehicle.name}.`, false, 'Undo', () => {
          if (store('garage', previous)) {
            state.garage = previous;
            renderGarage();
          }
        });
      };
      button.append(del);
    }
    button.setAttribute('aria-pressed', String(vehicle === state.vehicle));
    button.onclick = () => selectVehicle(vehicle);
    button.onkeydown = event => {
      if (event.key === 'Enter' || event.key === ' ') {
        event.preventDefault();
        selectVehicle(vehicle);
      }
    };
    ui.vehiclePresetsList.append(button);
  }
}

function selectVehicle(vehicle) {
  state.vehicle = vehicle;
  state.efficiency = Number(vehicle.mileage);
  const fuel = vehicleFuel(vehicle);
  const changeFuel = fuel !== 'petrol' || ['ev', 'cng'].includes(state.fuelType);
  if (changeFuel) state.fuelType = fuel;
  for (const [index, button] of Array.from(ui.vehiclePresetsList.children).entries()) {
    button.setAttribute('aria-pressed', String(state.garage[index] === vehicle));
  }
  const next = `/coast-${vehicleKind(vehicle)}.webp`;
  if (ui.tripScene.getAttribute('src') !== next) {
    ui.tripScene.src = next;
    if (!matchMedia('(prefers-reduced-motion: reduce)').matches) {
      ui.tripScene.animate?.([{ opacity: 0.65 }, { opacity: 1 }], { duration: 320 });
    }
  }
  ui.fuelTypeSelect.value = state.fuelType;
  haptic(7);
  showQuantities();
  if (changeFuel) rates.applyRate();
  else calculate();
}

function cleanDisplay(value) {
  if (!Number.isFinite(value) || value <= 0) return '';
  return Number(value.toFixed(2)) || Number(value.toFixed(4));
}

function showQuantities() {
  const u = units(state);
  ui.distanceInput.value = cleanDisplay(state.km * u.distanceFactor);
  ui.mileageInput.value = cleanDisplay(state.efficiency * u.mileageFactor);
  if (ui.studioUnitToggleBtn) ui.studioUnitToggleBtn.textContent = state.distanceUnit === 'miles' ? 'mi / MPG' : 'km / km/L';
}

function toggleUnits() {
  state.distanceUnit = state.distanceUnit === 'km' ? 'miles' : 'km';
  store('unit_system', state.distanceUnit);
  haptic(8);
  showQuantities();
  renderGarage();
  refresh();
}

function trip() {
  const u = units(state);
  const values = {
    currency: state.currency, currencySymbol: symbols[state.currency], vehicleName: state.vehicle.name,
    location: state.city, fuelType: state.fuelType, roundTrip: state.roundTrip,
    distance: state.km * u.distanceFactor * (state.roundTrip ? 2 : 1), distanceUnit: state.distanceUnit,
    mileage: state.efficiency * u.mileageFactor, price: ui.petrolPriceInput.valueAsNumber,
    passengers: state.passengers, splitMode: state.passengers > 1 ? ui.splitModeSelect.value : 'equal',
    additionalCost: Number(ui.additionalCostInput.value)
  };
  const totals = rideTotals(values);
  return totals ? { ...values, ...totals } : null;
}

function calculate() {
  const u = units(state);
  const ride = trip();
  const cost = value => money(value, state.currency);
  const total = ride?.totalCost || 0;
  const distance = state.km * u.distanceFactor * (state.roundTrip ? 2 : 1);
  ui.distanceSuffix.textContent = u.distance;
  ui.mileageSuffix.textContent = u.mileage === 'MPG (US)' ? 'MPG' : u.mileage;
  ui.mileageUnitBadge.title = `${u.mileage} · Switch mileage units`;
  ui.fuelTypeLabel.textContent = ui.fuelTypeSelect.selectedOptions[0].textContent;
  ui.distanceLabel.textContent = state.roundTrip ? 'One-way distance' : 'Distance';
  ui.priceSymbol.textContent = ui.addCostSuffix.textContent = ui.heroCurrency.textContent = symbols[state.currency];
  ui.petrolPriceSuffix.textContent = `/ ${u.rate}`;
  ui.passCountDisplay.value = state.passengers;
  ui.decPassBtn.disabled = state.passengers === 1;
  ui.incPassBtn.disabled = state.passengers === 20;
  ui.splitOptions.hidden = state.passengers === 1;
  ui.splitHeroBanner.hidden = state.passengers === 1 || !ride;
  ui.splitPeopleText.textContent = ride?.driverPays ? `Per passenger · driver pays ${cost(ride.fuelCost)}` : `Per rider · ${state.passengers} riders`;
  ui.heroPerPersonCost.textContent = ride ? cost(ride.perPersonCost) : '—';
  for (const button of tripButtons) button.setAttribute('aria-pressed', String((button.dataset.trip === 'round') === state.roundTrip));
  ui.summaryDistance.textContent = `${number(distance > 0 ? distance : 0)} ${u.distance}`;
  ui.heroTotalCost.textContent = amount(total);
  const length = cost(total).length;
  ui.heroTotalCost.parentElement.style.setProperty('--digits', Math.max(7, length));
  ui.stickyTotalCost.textContent = cost(total);
  ui.heroCostPerKm.textContent = ride ? `${cost(ride.costPerDistance)} per ${u.distance}` : 'Enter trip details';
  ui.metricFuelLiters.textContent = ride ? `${amount(ride.fuelNeeded)} ${u.rate}` : '—';
  ui.metricFuelCost.textContent = ride ? cost(ride.fuelCost) : '—';
  ui.metricExtraCost.textContent = cost(Math.max(0, Number(ui.additionalCostInput.value)));
  const fuel = ride?.fuelPercent || 0;
  const extra = total ? 100 - fuel : 0;
  ui.fuelBarFill.style.width = `${fuel}%`;
  ui.extraBarFill.style.width = `${extra}%`;
  ui.fuelPercent.textContent = fuel;
  ui.extraPercent.textContent = extra;
}

function validTrip() {
  if (!ui.calcForm.reportValidity()) return null;
  const ride = trip();
  if (!ride) notify('Check the distance, mileage and price.', true);
  return ride;
}

function saveRide(event) {
  const ride = validTrip();
  if (!ride || !journal.save(ride)) return;
  rates.record(ride.price);
  const bounds = event.currentTarget.getBoundingClientRect();
  confetti({ disableForReducedMotion: true, particleCount: 28, scalar: 0.72, ticks: 75,
    origin: { x: (bounds.left + bounds.width / 2) / innerWidth, y: bounds.top / innerHeight },
    colors: ['#ff6b34', '#249888', '#fbb64b', '#659bb5'], spread: 60, startVelocity: 23 });
}

function setTheme(dark) {
  document.documentElement.dataset.theme = dark ? 'dark' : 'light';
  document.querySelector('meta[name="theme-color"]').content = dark ? '#081318' : '#e8f2f4';
  ui.themeToggleBtn.title = `Switch to ${dark ? 'light' : 'dark'} glass`;
  ui.themeToggleBtn.setAttribute('aria-label', ui.themeToggleBtn.title);
  for (const btn of themeButtons) btn.setAttribute('aria-pressed', String((btn.dataset.themeChoice === 'dark') === dark));
}

function applyGlass(settings) {
  const root = document.documentElement;
  root.dataset.glass = settings.preset || 'frosted';
  root.style.setProperty('--glass-blur', `${settings.blur}px`);
  root.style.setProperty('--glass-alpha', (settings.opacity / 100).toFixed(2));
  if (ui.glassBlurSlider) ui.glassBlurSlider.value = settings.blur;
  if (ui.glassOpacitySlider) ui.glassOpacitySlider.value = settings.opacity;
  if (ui.glassBlurValue) ui.glassBlurValue.textContent = `${settings.blur}px`;
  if (ui.glassOpacityValue) ui.glassOpacityValue.textContent = `${settings.opacity}%`;
  if (ui.previewBlurReadout) ui.previewBlurReadout.textContent = `${settings.blur}px`;
  if (ui.previewTintReadout) ui.previewTintReadout.textContent = `${settings.opacity}%`;
  for (const btn of presetButtons) btn.setAttribute('aria-pressed', String(btn.dataset.glassPreset === settings.preset));
  store('glass', settings, true);
}

function setAccent(accent) {
  document.documentElement.dataset.accent = accent;
  store('accent', accent, true);
  for (const btn of accentButtons) btn.setAttribute('aria-pressed', String(btn.dataset.accentChoice === accent));
  if (!ui.trends.hidden) renderPage('trends');
}

function setPhoneFrame(enabled) {
  if (enabled) document.documentElement.dataset.phoneFrame = 'true';
  else delete document.documentElement.dataset.phoneFrame;
  store('phone_frame', enabled ? 'true' : 'false', true);
  ui.phoneFrameToggleBtn?.setAttribute('aria-pressed', String(enabled));
  ui.studioFrameToggleBtn?.setAttribute('aria-checked', String(enabled));
}

function renderPage(page) {
  if (page === 'history') journal.render();
  if (page === 'stations') rates.renderStations();
  if (page === 'trends') {
    ui.chartViewPriceBtn.setAttribute('aria-pressed', String(chartMode === 'prices'));
    ui.chartViewRidesBtn.setAttribute('aria-pressed', String(chartMode === 'rides'));
    for (const button of dayButtons) button.setAttribute('aria-pressed', String(Number(button.dataset.days) === chartDays));
    import('./trends.js').then(({ renderChart }) => {
      if (!ui.trends.hidden) renderChart(state, rates.observations(), journal.rides, chartMode, chartDays);
    }).catch(() => notify('Chart unavailable. Reopen the app when connected.', true));
  }
}

function refresh() {
  calculate();
  renderPage(document.body.dataset.page);
}

function networkStatus() {
  ui.offlineBanner.classList.toggle('hidden', navigator.onLine);
  if (!ui.stations.hidden) rates.renderStations();
}

// Theme, Glass Studio & App Settings listeners
ui.themeToggleBtn.onclick = () => {
  const dark = document.documentElement.dataset.theme !== 'dark';
  setTheme(dark);
  store('theme', dark ? 'dark' : 'light');
  haptic(8);
  if (!ui.trends.hidden) renderPage('trends');
};
for (const btn of themeButtons) {
  btn.onclick = () => {
    const dark = btn.dataset.themeChoice === 'dark';
    setTheme(dark);
    store('theme', dark ? 'dark' : 'light');
    haptic(8);
    if (!ui.trends.hidden) renderPage('trends');
  };
}

const currentGlass = () => {
  const stored = read('glass', { preset: 'frosted', blur: 22, opacity: 68 });
  return {
    preset: stored.preset || 'frosted',
    blur: Number.isFinite(stored.blur) ? stored.blur : 22,
    opacity: Number.isFinite(stored.opacity) ? stored.opacity : 68
  };
};
for (const btn of presetButtons) {
  btn.onclick = () => {
    const preset = btn.dataset.glassPreset;
    haptic(8);
    applyGlass({ preset, ...GLASS_PRESETS[preset] });
  };
}
ui.glassBlurSlider?.addEventListener('input', () => {
  applyGlass({ ...currentGlass(), preset: 'custom', blur: Number(ui.glassBlurSlider.value) });
});
ui.glassOpacitySlider?.addEventListener('input', () => {
  applyGlass({ ...currentGlass(), preset: 'custom', opacity: Number(ui.glassOpacitySlider.value) });
});
ui.resetGlassBtn?.addEventListener('click', () => {
  setTheme(false);
  store('theme', 'light');
  setAccent('coral');
  applyGlass({ preset: 'frosted', ...GLASS_PRESETS.frosted });
  haptic(10);
  notify('Restored default Frosted Glass look.');
});
for (const btn of accentButtons) {
  btn.onclick = () => {
    haptic(8);
    setAccent(btn.dataset.accentChoice);
  };
}

ui.phoneFrameToggleBtn?.addEventListener('click', () => {
  setPhoneFrame(document.documentElement.dataset.phoneFrame !== 'true');
  haptic(8);
});
ui.studioFrameToggleBtn?.addEventListener('click', () => {
  setPhoneFrame(document.documentElement.dataset.phoneFrame !== 'true');
  haptic(8);
});
ui.studioUnitToggleBtn?.addEventListener('click', toggleUnits);

const hapticsEnabled = read('haptics', 'true') !== 'false';
ui.hapticsToggleBtn?.setAttribute('aria-checked', String(hapticsEnabled));
ui.hapticsToggleBtn?.addEventListener('click', () => {
  const next = ui.hapticsToggleBtn.getAttribute('aria-checked') !== 'true';
  ui.hapticsToggleBtn.setAttribute('aria-checked', String(next));
  store('haptics', next ? 'true' : 'false', true);
  if (next) haptic(12);
});

// PWA Install Prompt
window.addEventListener('beforeinstallprompt', event => {
  event.preventDefault();
  deferredInstallPrompt = event;
  if (ui.installStatusText) ui.installStatusText.textContent = 'Ready to install on this device';
});
ui.installPwaBtn?.addEventListener('click', async () => {
  if (deferredInstallPrompt) {
    deferredInstallPrompt.prompt();
    const { outcome } = await deferredInstallPrompt.userChoice;
    deferredInstallPrompt = null;
    if (outcome === 'accepted') notify('FuelFlow Glass installed!');
  } else if (matchMedia('(display-mode: standalone)').matches) {
    notify('FuelFlow Glass is already installed as an app.');
  } else {
    notify('In Chrome on Android, tap menu (⋮) → Install app / Add to Home screen.');
  }
});

// Backup & Restore JSON
ui.exportJsonBtn?.addEventListener('click', () => {
  const keys = ['history', 'garage', 'custom_rates', 'station_rates', 'price_snapshots', 'user_location', 'unit_system', 'theme', 'accent', 'glass'];
  const payload = { app: 'FuelFlow Glass', version: 1, exportedAt: new Date().toISOString(), data: {} };
  for (const k of keys) {
    const raw = localStorage.getItem(`fuelflow_${k}`);
    if (raw !== null) payload.data[k] = raw;
  }
  const link = node('a');
  link.href = URL.createObjectURL(new Blob([JSON.stringify(payload, null, 2)], { type: 'application/json' }));
  link.download = `FuelFlow-Backup-${dayKey()}.json`;
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 1000);
  haptic(10);
  notify('Backup downloaded as JSON.');
});
ui.importJsonBtn?.addEventListener('click', () => ui.importJsonInput?.click());
ui.importJsonInput?.addEventListener('change', async event => {
  const file = event.target.files?.[0];
  event.target.value = '';
  if (!file) return;
  try {
    const parsed = JSON.parse(await file.text());
    const entries = parsed?.data && typeof parsed.data === 'object' ? parsed.data : null;
    if (!entries) throw new Error('Invalid');
    const allowed = new Set(['history', 'garage', 'custom_rates', 'station_rates', 'price_snapshots', 'user_location', 'unit_system', 'theme', 'accent', 'glass']);
    for (const [key, value] of Object.entries(entries)) {
      if (allowed.has(key) && typeof value === 'string') localStorage.setItem(`fuelflow_${key}`, value);
    }
    state.garage = read('garage', defaults);
    if (!state.garage.length) state.garage = defaults;
    state.vehicle = state.garage[0];
    state.efficiency = Number(state.vehicle.mileage);
    Object.assign(state, initialLocation());
    state.distanceUnit = read('unit_system', 'km') === 'miles' ? 'miles' : 'km';
    setTheme(read('theme', 'light') === 'dark');
    setAccent(read('accent', 'coral'));
    applyGlass(currentGlass());
    renderGarage();
    showQuantities();
    journal.reload();
    rates.reload();
    haptic(12);
    notify('Backup restored on this device.');
  } catch {
    notify('Could not read backup file. Choose a valid FuelFlow JSON backup.', true);
  }
});

// Trends & network
ui.chartViewPriceBtn.onclick = () => { chartMode = 'prices'; haptic(6); renderPage('trends'); };
ui.chartViewRidesBtn.onclick = () => { chartMode = 'rides'; haptic(6); renderPage('trends'); };
for (const button of dayButtons) button.onclick = () => { chartDays = Number(button.dataset.days); haptic(6); renderPage('trends'); };
window.addEventListener('online', networkStatus);
window.addEventListener('offline', networkStatus);

// Vehicle modal
function vehicleLabel() {
  const spec = units({ ...state, fuelType: vehicleFuel({ type: ui.vType.value }) });
  ui.vMileage.labels[0].textContent = `Efficiency (${spec.mileage})`;
  return spec;
}
ui.addVehicleBtn.onclick = () => {
  ui.vehicleForm.reset();
  vehicleLabel();
  ui.addVehicleModal.showModal();
};
ui.vType.onchange = vehicleLabel;
ui.cancelVehicleBtn.onclick = () => ui.addVehicleModal.close();
ui.vehicleForm.onsubmit = event => {
  event.preventDefault();
  const name = ui.vName.value.trim();
  if (!name) return ui.vName.focus();
  const vehicle = { id: `v_${Date.now()}`, name, mileage: ui.vMileage.valueAsNumber / vehicleLabel().mileageFactor, type: ui.vType.value };
  const next = [...state.garage, vehicle];
  if (!store('garage', next)) return;
  state.garage = next;
  ui.addVehicleModal.close();
  renderGarage();
  selectVehicle(vehicle);
  notify(`${name} added to your garage.`);
};

// Calculator controls
for (const button of tripButtons) button.onclick = () => {
  state.roundTrip = button.dataset.trip === 'round';
  haptic(7);
  calculate();
};
for (const button of document.querySelectorAll('[data-dist]')) button.onclick = () => {
  const factor = units(state).distanceFactor;
  state.km = Math.max(0, state.km || 0) + Number(button.dataset.dist) / factor;
  ui.distanceInput.value = cleanDisplay(state.km * factor);
  haptic(6);
  calculate();
};
ui.distanceUnitBadge.onclick = ui.mileageUnitBadge.onclick = toggleUnits;
ui.fuelTypeSelect.onchange = () => {
  state.fuelType = ui.fuelTypeSelect.value;
  haptic(7);
  showQuantities();
  ui.stationForm.reset();
  rates.applyRate();
};
ui.decPassBtn.onclick = () => { state.passengers = Math.max(1, state.passengers - 1); haptic(6); calculate(); };
ui.incPassBtn.onclick = () => { state.passengers = Math.min(20, state.passengers + 1); haptic(6); calculate(); };
ui.calcForm.oninput = event => {
  const input = event.target;
  if (input === ui.distanceInput) state.km = input.valueAsNumber / units(state).distanceFactor;
  if (input === ui.mileageInput) state.efficiency = input.valueAsNumber / units(state).mileageFactor;
  calculate();
};
ui.calcForm.onsubmit = event => event.preventDefault();
ui.resetFormBtn.onclick = () => {
  state.km = 0;
  state.passengers = 1;
  state.roundTrip = false;
  state.efficiency = Number(state.vehicle.mileage);
  ui.splitModeSelect.value = 'equal';
  ui.additionalCostInput.value = '';
  haptic(9);
  showQuantities();
  rates.applyRate();
};
ui.stickySaveBtn.onclick = ui.saveRideBtn.onclick = saveRide;
ui.openShareModalBtn.onclick = () => {
  const ride = validTrip();
  if (ride) share(ride);
};

// Boot
setTheme(document.documentElement.dataset.theme === 'dark');
setAccent(read('accent', 'coral'));
applyGlass(currentGlass());
setPhoneFrame(read('phone_frame', 'false') === 'true');
networkStatus();
renderGarage();
showQuantities();
rates.applyRate();
setupInterface(renderPage);

if (import.meta.env.PROD && 'serviceWorker' in navigator) {
  navigator.serviceWorker.register('/sw.js').catch(() => {
    if (navigator.onLine) notify('Offline setup unavailable. You can still calculate rides.', true);
  });
}
