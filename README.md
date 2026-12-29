# FuelFlow Glass — Native Android App (Flutter)

A **100% native Android frosted glass (Glassmorphism) ride cost calculator app** built with **Flutter 3.50 & Kotlin** — **not a WebView wrapper** — featuring real hardware-accelerated `BackdropFilter` blur, Material 3 navigation, native Android bottom sheets, haptic feedback, system Share Sheet (`Intent.ACTION_SEND`), offline persistent JSON storage (`filesDir`), and exact FuelFlow calculation math.

## Download Native Android APK

- **Direct APK Download (17.9 MB, ARM64, Android 7.0 – 16):**  
  [Download FuelFlow-Glass.apk](https://fuelflow-glass-app.vercel.app/downloads/FuelFlow-Glass.apk)  
  *(Also available directly in this repo at `public/downloads/FuelFlow-Glass.apk`)*
- **Live Web Preview & API Host (Vercel):**  
  [fuelflow-glass-app.vercel.app](https://fuelflow-glass-app.vercel.app)

## App Architecture (`lib/` & `android/`)

- **Zero WebView!** Pure Flutter/Skia/Impeller native rendering compiled to ARM64 machine code.
- **`lib/models/fuel_data.dart`**: 30+ regional fuel rates (India + International + 6-digit Indian PIN lookup), vehicle garage, rides, pump quotes, price snapshots, and exact unit-independent fuel cost math.
- **`lib/widgets/glass_widgets.dart`**: Real `BackdropFilter` `GlassCard`, luminous `AmbientGlassBackground`, floating pill `GlassBottomNav`, slide-up `showGlassSheet`, and custom `TrendChartPainter`.
- **`lib/screens/calculator_screen.dart`**: Coastal hero card with frosted overlay, One-way / Round-trip toggle, vehicle garage with add/remove + Undo, quick distance chips (`+5/+15/+30/+50`), `km ↔ mi` / `km/L ↔ MPG`, 5 fuel types, custom overrides, bill splitting, and Share Receipt sheet.
- **`lib/screens/secondary_screens.dart`**: Ride **History** (KPIs, search, fuel filter chips, edit, Undo delete), **Trends** (Low/Avg/High + 7D/30D/90D smooth Bezier chart), **Fuel Stations** (Google Maps launcher + lowest-price comparison badge), and **Glass Studio** (live preview, Crystal/Frosted/Ultra presets, blur `0–36px` & opacity sliders, Light/Dark glass, 4 accent palettes, haptics).
- **`android/app/src/main/kotlin/com/fuelflow/fuelflow_glass/MainActivity.kt`**: Native Kotlin `MethodChannel` bridging local file storage (`fuelflow_store.json`), Android Share Sheet, and external Google Maps / WhatsApp intents.

## Build From Source (Flutter)

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

## Test & Verification

- `flutter analyze`: **0 issues**
- `flutter test`: **9/9 passing**
- `apksigner verify`: **Valid signed APK** (`com.fuelflow.fuelflow_glass`, `minSdk 24`, `targetSdk 36`)
- `npm test` (web companion & serverless API): **9/9 passing**

## Data Notice

Built-in regional fuel rates and `/api/fuel-price` are **planning estimates**, not live pump quotes. Always confirm the rate at the station or save your own rate inside the app.

## Links

- App repository: [S0u1k/app](https://github.com/S0u1k/app)
- Original web repo: [S0u1k/petrol-ride-cost-calculator](https://github.com/S0u1k/petrol-ride-cost-calculator)
