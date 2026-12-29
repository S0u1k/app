import { Chart, LineElement, PointElement, LineController, CategoryScale, LinearScale, Tooltip, Filler } from 'chart.js';
import { priceSeries, fuelNames, units, dayKey } from './trip.js';
import { rideDate } from './journal.js';
import { money } from './preferences.js';
import { ui } from './interface.js';

Chart.register(LineElement, PointElement, LineController, CategoryScale, LinearScale, Tooltip, Filler);
let chart;

export function renderChart(state, observations, rides, mode, days) {
  chart?.destroy();
  chart = null;
  const prices = mode === 'prices';
  const unit = prices ? `/${units(state).rate}` : '';
  const format = value => `${money(value, state.currency)}${unit}`;
  const totals = new Map();
  if (!prices) {
    for (const ride of rides) {
      const date = rideDate(ride);
      if (!date || ride.currency !== state.currency) continue;
      const key = dayKey(date);
      totals.set(key, (totals.get(key) || 0) + Math.round(ride.totalCost * 100));
    }
  }
  const daily = Array.from(totals, ([date, cents]) => ({ date, price: cents / 100 }));
  const series = priceSeries(prices ? observations : daily, days);
  ui.chartTitle.textContent = prices ? 'Fuel price history' : 'Daily ride costs';
  ui.historyLocationSub.textContent = prices ? `${state.city} · ${fuelNames[state.fuelType]} · ${state.currency}${unit}` : `All locations · ${state.currency} rides only`;
  ui.priceTrendBanner.hidden = ui.priceTrendChart.parentElement.hidden = !series.length;
  if (ui.trendStatsRow) ui.trendStatsRow.hidden = !series.length;
  ui.emptyTrend.hidden = Boolean(series.length);
  if (!series.length) {
    ui.emptyTrendTitle.textContent = `No ${prices ? 'rates' : 'rides'} in the last ${days} days`;
    ui.emptyTrendHint.textContent = prices ? 'Save a rate in the calculator to start tracking prices.' : 'Save a ride in this currency or choose a longer time period.';
    return;
  }

  const values = series.map(row => row.price);
  const low = Math.min(...values);
  const high = Math.max(...values);
  const avg = values.reduce((sum, v) => sum + v, 0) / values.length;
  if (ui.trendStatLow) ui.trendStatLow.textContent = format(low);
  if (ui.trendStatAvg) ui.trendStatAvg.textContent = format(avg);
  if (ui.trendStatHigh) ui.trendStatHigh.textContent = format(high);

  const last = values.at(-1);
  const delta = last - values[0];
  ui.trendBadge.textContent = prices ? format(last) : format(values.reduce((sum, v) => sum + v, 0));
  ui.trendDesc.textContent = !prices ? `Total over the last ${days} days` : series.length === 1
    ? 'One daily rate recorded. Check back after another day.'
    : `${delta > 0 ? 'Up' : delta < 0 ? 'Down' : 'Unchanged'}${delta ? ` ${format(Math.abs(delta))}` : ''} across ${series.length} recorded days`;
  const palette = getComputedStyle(document.documentElement);
  const token = key => palette.getPropertyValue(`--${key}`).trim();
  const color = token(prices ? 'teal' : 'accent-text');
  const labels = series.map(row => new Date(`${row.date}T12:00:00`).toLocaleDateString('en-GB', { day: 'numeric', month: 'short' }));
  ui.priceTrendChart.setAttribute('aria-label', `${ui.chartTitle.textContent}: ${labels.map((label, i) => `${label}: ${format(values[i])}`).join(', ')}`);
  chart = new Chart(ui.priceTrendChart, {
    type: 'line',
    data: { labels, datasets: [{ data: values, borderWidth: 3, borderColor: color,
      backgroundColor: `${color}1f`, pointBackgroundColor: token('card'), pointBorderColor: color, pointBorderWidth: 2,
      pointRadius: series.length > 30 ? 2.5 : 5, pointHoverRadius: 7, tension: 0.24, cubicInterpolationMode: 'monotone', fill: true }] },
    options: {
      animation: matchMedia('(prefers-reduced-motion: reduce)').matches ? false : { duration: 280 },
      responsive: true, maintainAspectRatio: false, interaction: { intersect: false, mode: 'index' },
      scales: {
        x: { offset: true, grid: { display: false }, ticks: { color: token('muted'), maxRotation: 0, maxTicksLimit: 7 } },
        y: { beginAtZero: !prices, grace: '10%', grid: { color: token('line') }, ticks: { color: token('muted'), maxTicksLimit: 6, precision: 2, callback: value => money(value, state.currency) } }
      },
      plugins: { tooltip: { displayColors: false, callbacks: { label: context => format(context.parsed.y) } } }
    }
  });
}
