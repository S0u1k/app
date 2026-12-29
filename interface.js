import { createElement, createIcons, Calculator, History, ChartLine, Fuel, MapPin, ChevronDown,
  ChevronRight, Sun, Moon, WifiOff, ArrowRight, ArrowLeftRight, Plus, Minus, RotateCcw, Route,
  Gauge, Info, Settings2, Droplet, Ticket, UsersRound, Bookmark, Share2, Trash2, Download,
  Wallet, LocateFixed, Check, SquarePen, ArrowUpRight, Navigation, ReceiptText, MessageCircle, X,
  Sparkles, Search, Upload, Copy, Smartphone } from 'lucide';

const icons = { Calculator, History, ChartLine, Fuel, MapPin, ChevronDown, ChevronRight, Sun, Moon,
  WifiOff, ArrowRight, ArrowLeftRight, Plus, Minus, RotateCcw, Route, Gauge, Info, Settings2,
  Droplet, Ticket, UsersRound, Bookmark, Share2, Trash2, Download, Wallet, LocateFixed,
  Check, SquarePen, ArrowUpRight, Navigation, ReceiptText, MessageCircle, X,
  Sparkles, Search, Upload, Copy, Smartphone };

export const ui = Object.fromEntries(Array.from(document.querySelectorAll('[id]'), element => [element.id, element]));

export function icon(name) {
  const svg = createElement(icons[name]);
  svg.setAttribute('aria-hidden', 'true');
  return svg;
}

export function node(tag, className, text) {
  const element = document.createElement(tag);
  if (className) element.className = className;
  if (text != null) element.textContent = text;
  return element;
}

export function action(label, glyph, onClick, className = 'icon-btn ripple-target') {
  const button = node('button', className);
  button.type = 'button';
  button.title = label;
  button.setAttribute('aria-label', label);
  button.append(icon(glyph));
  button.addEventListener('click', onClick);
  return button;
}

export function vehicleKind(vehicle) {
  if (/suv|heavy/i.test(vehicle?.type)) return 'suv';
  if (/scooter|bike/i.test(vehicle?.type)) return 'scooter';
  return 'sedan';
}

export function updateHistoryBadge(count) {
  for (const badge of [ui.historyNavBadge, ui.historyNavBadgeDesktop]) {
    if (!badge) continue;
    badge.textContent = count > 99 ? '99+' : String(count);
    badge.hidden = count === 0;
  }
}

function setupRipples() {
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  document.addEventListener('pointerdown', event => {
    const target = event.target.closest('.ripple-target');
    if (!target || target.disabled || target.getAttribute('aria-disabled') === 'true') return;
    if (target.type === 'submit' || target.closest('dialog')) return;
    const rect = target.getBoundingClientRect();
    const size = Math.max(rect.width, rect.height);
    const wave = document.createElement('span');
    wave.className = 'ripple-wave';
    wave.style.width = wave.style.height = `${size}px`;
    wave.style.left = `${event.clientX - rect.left - size / 2}px`;
    wave.style.top = `${event.clientY - rect.top - size / 2}px`;
    target.append(wave);
    setTimeout(() => wave.remove(), 540);
  }, { passive: true });
}

function updateClock() {
  if (!ui.sbClock) return;
  const now = new Date();
  ui.sbClock.textContent = now.toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit' });
}

export function setupInterface(onPageChange) {
  createIcons({ icons, attrs: { 'aria-hidden': 'true' } });
  setupRipples();
  updateClock();
  setInterval(updateClock, 30000);

  for (const dialog of document.querySelectorAll('dialog')) {
    const title = dialog.querySelector('h3');
    title.id = `${dialog.id}-title`;
    dialog.setAttribute('aria-labelledby', title.id);
    const close = dialog.querySelector('.close-modal-btn');
    close.replaceChildren(icon('X'));
    close.addEventListener('click', () => dialog.close());
    dialog.addEventListener('click', event => {
      if (event.target !== dialog || !dialog.open) return;
      const rect = dialog.getBoundingClientRect();
      if (event.clientX < rect.left || event.clientX > rect.right ||
          event.clientY < rect.top || event.clientY > rect.bottom) dialog.close();
    });
  }

  const pages = Array.from(document.querySelectorAll('main > .page'));
  const links = document.querySelectorAll('.desktop-nav a, .bottom-nav a');
  function navigate() {
    const selected = pages.find(page => page.id === location.hash.slice(1)) || pages[0];
    for (const page of pages) page.hidden = page !== selected;
    for (const link of links) {
      if (link.hash === `#${selected.id}`) link.setAttribute('aria-current', 'page');
      else link.removeAttribute('aria-current');
    }
    document.body.dataset.page = selected.id;
    document.title = `FuelFlow — ${selected.querySelector('h1').textContent.replace(/\.$/, '')}`;
    onPageChange(selected.id);
    window.scrollTo({ top: 0, behavior: 'instant' });
    ui.appShell?.scrollTo?.({ top: 0, behavior: 'instant' });
  }
  window.addEventListener('hashchange', navigate);
  navigate();

  const breakdown = document.getElementById('breakdown');
  document.getElementById('jumpToTotal').addEventListener('click', () => {
    breakdown.scrollIntoView({ block: 'center', behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'instant' : 'smooth' });
  });
  const shortcut = document.querySelector('.mobile-sticky-bar');
  if ('IntersectionObserver' in window) {
    new IntersectionObserver(([entry]) => {
      shortcut.hidden = entry.isIntersecting;
    }).observe(breakdown);
  } else shortcut.hidden = true;
}
