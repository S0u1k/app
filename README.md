# FuelFlow Glass — Android-Style Ride Cost Calculator App

An Android-inspired **frosted glass UI (glassmorphism)** app built from [FuelFlow (`petrol-ride-cost-calculator`)](https://github.com/S0u1k/petrol-ride-cost-calculator). It runs as an **installable offline PWA** hosted on Vercel **and** ships with a zero-dependency **native Android APK** project that bundles the entire app offline.

## Features

- **Optical Glass UI & Glass Studio (`#glass`)**
  - Customizable **backdrop blur (`0px`–`36px`)**, **surface opacity (`32%`–`92%`)**, and one-tap presets (**Crystal**, **Frosted**, **Ultra**).
  - **Light Glass** & **Dark Glass** themes with ambient coastal orbs and dimmed dark-mode hero artwork.
  - **4 accent palettes**: Coral, Teal, Emerald, and Ocean.
  - **Live Glass Filter Preview** card right inside Settings.
  - **Desktop Android Phone Frame preview** button to inspect the exact mobile shell on wide screens.
- **Android-First App Shell**
  - Floating frosted-glass **bottom navigation dock** (`Ride`, `History`, `Trends`, `Pumps`, `Glass`) with saved-ride badge count.
  - Slide-up **glass bottom sheets** with drag handles for all modals.
  - Touch ripple animations, optional haptic feedback (`navigator.vibrate`), and Android **System Share Sheet** (`navigator.share`).
- **Complete Trip Calculator**
  - One-way & round-trip calculation with exact internal metric precision and clean 2-decimal unit display (`km` ↔ `mi`, `km/L` ↔ `MPG`).
  - Illustrated vehicle garage (Scooter, Sedan, SUV) + add/remove custom vehicles with **Undo** support.
  - Regular petrol, Premium petrol, Diesel, CNG, and EV charging rates across regional presets + custom overrides.
  - Extra costs/tolls and bill splitting (**Split equally** or **Driver pays fuel, others split extras**).
- **Ride History (`#history`)**
  - Lifetime stats glass cards, live search, and fuel-type filter chips.
  - Edit saved rides with live preview, delete with **Undo** snackbar, and export CSV.
- **Trends (`#trends`) & Stations (`#stations`)**
  - Interactive Chart.js fuel price & daily ride-cost charts with **7D / 30D / 90D** windows and **Low / Average / High** summary chips.
  - Google Maps nearby station search links and local pump price comparison with automatic **Lowest** badge.
- **Offline, Backup & Native Android**
  - Versioned Service Worker precaches the shell, fonts, icons, artwork, and charts.
  - Full **JSON backup & restore** for garage, history, custom rates, and Glass UI preferences.
  - Reproducible native Android WebView APK build script (`android/build-apk.sh`) producing a signed `FuelFlow-Glass.apk`.

## Development

```sh
npm ci
npm test        # Run calculation & unit tests
npm run dev     # Start local dev server
npm run build   # Build production bundle & versioned service worker
npm run preview # Preview production build with offline support
```

## Build the Android APK

Requires OpenJDK and the Android SDK (`platforms/android-35` and `build-tools/35.0.0`).

```sh
npm run build:apk
# Output: android/build/FuelFlow-Glass.apk
```

Download the prebuilt signed APK directly from the hosted app (`/downloads/FuelFlow-Glass.apk`) or from the `public/downloads/` folder in this repository.

## Data Notice

Built-in regional fuel prices and `/api/fuel-price` are **planning estimates**, not live pump quotes. Always confirm the rate at the station or enter your own override.

## Related

- Original repository: [S0u1k/petrol-ride-cost-calculator](https://github.com/S0u1k/petrol-ride-cost-calculator)
- App repository: [S0u1k/app](https://github.com/S0u1k/app)
- Live app: [fuelflow-glass-app.vercel.app](https://fuelflow-glass-app.vercel.app)
