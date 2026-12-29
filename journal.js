import { symbols } from './regions.js';
import { units, rideTotals, distanceTotal, fuelNames, dayKey } from './trip.js';
import { action, icon, node, ui, updateHistoryBadge } from './interface.js';
import { formatDate, money, number, read, store, notify, haptic } from './preferences.js';

function normalized(ride) {
  const original = Object.keys(symbols).find(code => symbols[code] === ride.currencySymbol);
  return { distanceUnit: 'km', fuelType: 'petrol', splitMode: 'equal', passengers: 1,
    additionalCost: 0, currency: original || 'INR', ...ride };
}

export function rideDate(ride) {
  const time = ride.createdAt || Number(String(ride.id).match(/^ride_(\d{13})/)?.[1]);
  return Number.isFinite(time) ? new Date(time) : null;
}

function csvCell(value) {
  const text = String(value ?? '');
  const safe = /^[\s]*[=+\-@]/.test(text) ? `'${text}` : text;
  return `"${safe.replaceAll('"', '""')}"`;
}

function exportCSV(rides) {
  const rows = [['Date', 'Location', 'Vehicle', 'Trip', 'Total distance', 'Unit', 'Mileage', 'Efficiency unit', 'Fuel', 'Price', 'Price unit', 'Extras', 'Currency', 'Total', 'Riders', 'Split', 'Per rider / passenger']];
  for (const r of rides) {
    const u = units(r);
    rows.push([r.date, r.location, r.vehicleName, r.roundTrip ? 'Round trip' : 'One way', r.distance, u.distance,
      r.mileage, u.mileage, fuelNames[r.fuelType], r.price, u.rate, r.additionalCost, r.currency,
      Number(r.totalCost).toFixed(2), r.passengers, r.splitMode, Number(r.perPersonCost ?? r.totalCost).toFixed(2)]);
  }
  const csv = rows.map(row => row.map(csvCell).join(',')).join('\r\n');
  const link = node('a');
  link.href = URL.createObjectURL(new Blob(['\ufeff', csv], { type: 'text/csv;charset=utf-8' }));
  link.download = `FuelFlow-${dayKey()}.csv`;
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 1000);
}

export function setupJournal(state) {
  let rides = read('history', []).map(normalized);
  let editing;
  let fuelFilter = 'all';
  let searchQuery = '';
  const filterChips = document.querySelectorAll('[data-fuel-filter]');

  updateHistoryBadge(rides.length);

  function update(next) {
    if (!store('history', next)) return false;
    rides = next;
    updateHistoryBadge(rides.length);
    if (!ui.history.hidden) render();
    return true;
  }

  function save(ride) {
    const now = new Date();
    const entry = { ...ride, id: `ride_${now.getTime()}`, createdAt: now.getTime(),
      date: now.toLocaleString('en-GB', { dateStyle: 'medium', timeStyle: 'short' }), isOffline: !navigator.onLine };
    if (!update([entry, ...rides])) return false;
    haptic(14);
    notify('Ride saved to history on this device.');
    return true;
  }

  function filteredRides() {
    const q = searchQuery.trim().toLowerCase();
    return rides.filter(ride => {
      if (fuelFilter !== 'all' && ride.fuelType !== fuelFilter) return false;
      if (!q) return true;
      return `${ride.vehicleName} ${ride.location || ''} ${fuelNames[ride.fuelType] || ''}`.toLowerCase().includes(q);
    });
  }

  function render() {
    updateHistoryBadge(rides.length);
    ui.clearHistoryBtn.disabled = ui.exportHistoryBtn.disabled = rides.length === 0;
    ui.statTotalRides.textContent = rides.length;
    ui.statTotalDistance.textContent = `${number(distanceTotal(rides, state.distanceUnit))} ${units(state).distance}`;
    const totals = new Map();
    for (const r of rides) totals.set(r.currency, (totals.get(r.currency) || 0) + Math.round(r.totalCost * 100));
    if (!totals.size) totals.set(state.currency, 0);
    ui.statTotalSpent.replaceChildren(...Array.from(totals, ([currency, cents]) => node('span', '', money(cents / 100, currency))));

    const list = filteredRides();
    ui.historyTableBody.replaceChildren();
    if (!list.length) {
      const row = node('tr', 'empty-row');
      const cell = node('td');
      cell.colSpan = 7;
      const empty = node('div', 'empty-state');
      if (!rides.length) {
        const go = node('a', 'text-action primary-text ripple-target', 'Calculate a ride');
        go.href = '#calculator';
        go.append(icon('ArrowRight'));
        empty.append(icon('ReceiptText'), node('h3', '', 'No saved rides yet'), node('p', '', 'Save a ride in the calculator to keep it here on this device.'), go);
      } else {
        const reset = node('button', 'text-action primary-text ripple-target', 'Clear filters');
        reset.type = 'button';
        reset.onclick = () => {
          searchQuery = '';
          fuelFilter = 'all';
          ui.historySearchInput.value = '';
          for (const chip of filterChips) chip.setAttribute('aria-pressed', String(chip.dataset.fuelFilter === 'all'));
          render();
        };
        empty.append(icon('Search'), node('h3', '', 'No matching rides'), node('p', '', 'Try a different vehicle name, city, or fuel filter.'), reset);
      }
      cell.append(empty);
      row.append(cell);
      ui.historyTableBody.append(row);
      return;
    }

    for (const ride of list) {
      const u = units(ride);
      const row = node('tr', 'ride-row');
      function cell(label, value, detail) {
        const item = node('td');
        item.dataset.label = label;
        if (value !== undefined) item.append(node('strong', '', value));
        if (detail) item.append(node('small', '', detail));
        row.append(item);
        return item;
      }
      const title = cell('Vehicle', ride.vehicleName, ride.date);
      if (ride.location) title.append(node('small', '', ride.location));
      cell('Distance', `${number(ride.distance)} ${u.distance}`, ride.roundTrip ? 'Round trip' : '');
      cell('Mileage', `${number(ride.mileage)} ${u.mileage}`);
      cell('Rate', `${money(ride.price, ride.currency)}/${u.rate}`, fuelNames[ride.fuelType]);
      cell('Total cost', money(ride.totalCost, ride.currency));
      const driver = ride.splitMode === 'driver_pays' && ride.passengers > 1;
      cell(driver ? 'Per passenger' : 'Per rider', ride.passengers > 1 ? money(ride.perPersonCost, ride.currency) : '—',
        driver ? `Driver: ${money(ride.fuelCost, ride.currency)}` : ride.passengers > 1 ? `${ride.passengers} riders` : 'Solo');
      const actions = node('div', 'row-actions');
      actions.append(
        action(`Edit ${ride.vehicleName}`, 'SquarePen', () => edit(ride)),
        action(`Delete ${ride.vehicleName}`, 'Trash2', () => {
          const previous = [...rides];
          if (update(rides.filter(item => item !== ride))) {
            haptic(10);
            notify('Ride deleted.', false, 'Undo', () => update(previous));
          }
        }, 'icon-btn danger ripple-target')
      );
      cell('Actions').append(actions);
      ui.historyTableBody.append(row);
    }
  }

  function edit(ride) {
    editing = ride;
    const u = units(ride);
    const fill = (input, value, label) => {
      input.value = value;
      if (label) input.labels[0].textContent = label;
    };
    fill(ui.editVehicleName, ride.vehicleName);
    fill(ui.editDistance, ride.distance, `Total distance (${u.distance})`);
    fill(ui.editMileage, ride.mileage, `Mileage (${u.mileage})`);
    fill(ui.editPrice, ride.price, `${fuelNames[ride.fuelType]} (${symbols[ride.currency]}/${u.rate})`);
    fill(ui.editExtraCost, ride.additionalCost, `Extra costs (${symbols[ride.currency]})`);
    fill(ui.editPassengers, ride.passengers);
    preview();
    ui.editRideModal.showModal();
  }
  function preview() {
    const values = { ...editing, vehicleName: ui.editVehicleName.value.trim(), distance: ui.editDistance.valueAsNumber,
      mileage: ui.editMileage.valueAsNumber, price: ui.editPrice.valueAsNumber, additionalCost: Number(ui.editExtraCost.value),
      passengers: ui.editPassengers.valueAsNumber };
    const amounts = rideTotals(values);
    ui.editPreviewTotal.textContent = amounts ? money(amounts.totalCost, values.currency) : '—';
    ui.editPreviewSplitRow.hidden = !amounts || values.passengers < 2;
    ui.editSplitLabel.textContent = amounts?.driverPays ? 'Per passenger (driver pays fuel)' : 'Per rider';
    ui.editPreviewPerPerson.textContent = amounts ? money(amounts.perPersonCost, values.currency) : '—';
    return amounts && values.vehicleName ? { ...values, ...amounts } : null;
  }

  ui.historySearchInput?.addEventListener('input', event => {
    searchQuery = event.target.value;
    render();
  });
  for (const chip of filterChips) {
    chip.onclick = () => {
      fuelFilter = chip.dataset.fuelFilter;
      for (const other of filterChips) other.setAttribute('aria-pressed', String(other === chip));
      haptic(6);
      render();
    };
  }
  ui.editRideForm.oninput = preview;
  ui.editRideForm.onsubmit = event => {
    event.preventDefault();
    const changed = preview();
    if (!changed) return notify('Check the vehicle name and amounts.', true);
    if (update(rides.map(ride => ride === editing ? changed : ride))) {
      ui.editRideModal.close();
      haptic(10);
      notify('Ride updated.');
    }
  };
  ui.cancelEditRideBtn.onclick = () => ui.editRideModal.close();
  ui.exportHistoryBtn.onclick = () => exportCSV(rides);
  ui.clearHistoryBtn.onclick = () => {
    if (confirm('Permanently delete all saved rides on this device?')) {
      const previous = [...rides];
      if (update([])) notify('Ride history cleared.', false, 'Undo', () => update(previous));
    }
  };

  return {
    save,
    render,
    reload() {
      rides = read('history', []).map(normalized);
      updateHistoryBadge(rides.length);
      if (!ui.history.hidden) render();
    },
    get rides() { return rides; }
  };
}

export function setupReceipt() {
  let receipt = '';
  if (ui.nativeShareBtn) {
    ui.nativeShareBtn.hidden = typeof navigator.share !== 'function';
    ui.nativeShareBtn.onclick = async () => {
      try {
        await navigator.share({ title: 'FuelFlow · Ride receipt', text: receipt });
        haptic(8);
      } catch {}
    };
  }
  ui.copyReceiptTextBtn.onclick = async () => {
    try {
      await navigator.clipboard.writeText(receipt);
      haptic(8);
      notify('Receipt copied.');
    } catch {
      const text = node('textarea', 'copy-fallback');
      text.value = receipt;
      text.readOnly = true;
      ui.shareModal.append(text);
      text.select();
      try {
        if (!document.execCommand('copy')) throw new Error('Copy unavailable');
        notify('Receipt copied.');
      } catch {
        const range = document.createRange();
        range.selectNodeContents(ui.receiptPaper);
        window.getSelection().removeAllRanges();
        window.getSelection().addRange(range);
        notify('Select and copy the receipt text manually.', true);
      } finally { text.remove(); }
    }
  };
  ui.shareWhatsappBtn.onclick = () => window.open(`https://wa.me/?text=${encodeURIComponent(receipt)}`, '_blank', 'noopener,noreferrer');
  return ride => {
    const u = units(ride);
    const cost = value => money(value, ride.currency);
    ui.receiptDate.textContent = formatDate(new Date());
    ui.rVehicle.textContent = ride.vehicleName;
    ui.rLoc.textContent = ride.location;
    ui.receiptRoute.textContent = ride.roundTrip ? 'Round trip' : 'One way';
    ui.rDist.textContent = `${number(ride.distance)} ${u.distance}`;
    ui.rMileage.textContent = `${number(ride.mileage)} ${u.mileage}`;
    ui.receiptFuel.textContent = fuelNames[ride.fuelType];
    ui.rRate.textContent = `${cost(ride.price)}/${u.rate}`;
    ui.rLiters.textContent = `${number(ride.fuelNeeded)} ${u.rate}`;
    ui.rFuelCost.textContent = cost(ride.fuelCost);
    ui.rExtra.textContent = cost(ride.additionalCost);
    ui.rTotal.textContent = cost(ride.totalCost);
    ui.rSplitRow.hidden = ride.passengers < 2;
    const others = ride.passengers - 1;
    ui.receiptSplit.textContent = ride.driverPays ? `Driver pays fuel · ${others} passenger${others === 1 ? '' : 's'}` : `Per rider (${ride.passengers} riders)`;
    ui.rPerPerson.textContent = `${cost(ride.perPersonCost)} each`;
    const rows = Array.from(ui.receiptPaper.querySelectorAll('.receipt-row:not([hidden])'), row => `${row.firstElementChild.textContent}: ${row.lastElementChild.textContent}`);
    receipt = [`FuelFlow · Ride receipt · ${ui.receiptDate.textContent}`, ...rows].join('\n');
    ui.shareModal.showModal();
  };
}
