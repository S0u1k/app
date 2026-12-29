import { symbols } from './regions.js';
import { ui, node, icon } from './interface.js';

const decimals = new Intl.NumberFormat('en-IN', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
const short = new Intl.NumberFormat('en-IN', { maximumFractionDigits: 2 });
export const number = value => short.format(value);
export const amount = value => decimals.format(value);
export const money = (value, currency) => `${currency === 'AED' ? 'AED ' : symbols[currency]}${amount(value)}`;
export const formatDate = date => date.toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' });

export function haptic(ms = 9) {
  try {
    if (localStorage.getItem('fuelflow_haptics') === 'false') return;
    navigator.vibrate?.(ms);
  } catch {}
}

let timeout;
export function notify(message, error = false, actionLabel = null, onAction = null) {
  clearTimeout(timeout);
  const toast = node('div', 'toast');
  toast.append(icon(error ? 'Info' : 'Check'), document.createTextNode(message));
  if (actionLabel && typeof onAction === 'function') {
    const btn = node('button', 'toast-undo', actionLabel);
    btn.type = 'button';
    btn.onclick = () => {
      clearTimeout(timeout);
      ui.toastContainer.replaceChildren();
      haptic(12);
      onAction();
    };
    toast.append(btn);
  }
  const modal = document.querySelector('dialog[open]');
  if (modal) {
    modal.append(ui.toastContainer);
    modal.addEventListener('close', () => document.body.append(ui.toastContainer), { once: true });
  }
  ui.toastContainer.replaceChildren(toast);
  timeout = setTimeout(() => ui.toastContainer.replaceChildren(), actionLabel ? 5200 : 3100);
}

// Preserve existing fuelflow_ storage keys and plain-string preferences.
export function read(key, fallback) {
  try {
    const raw = localStorage.getItem(`fuelflow_${key}`);
    if (raw === null) return fallback;
    const value = typeof fallback === 'string' ? raw : JSON.parse(raw);
    if (value === null || typeof value !== typeof fallback || Array.isArray(value) !== Array.isArray(fallback)) return fallback;
    return value;
  } catch { return fallback; }
}

export function store(key, value, silent = false) {
  try {
    localStorage.setItem(`fuelflow_${key}`, typeof value === 'string' ? value : JSON.stringify(value));
    return true;
  } catch {
    if (!silent) notify('Could not save. Check your browser’s storage settings and free space.', true);
    return false;
  }
}
