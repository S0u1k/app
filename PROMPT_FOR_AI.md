# FuelFlow — Project context

FuelFlow is a mobile-first trip calculator. It estimates fuel and extra costs for one-way or round trips, splits costs, and saves a garage, a ride log and fuel prices on the current device. It is a vanilla JavaScript and CSS app built with Vite.

## Design and interactions

- The coastal illustration changes with the selected scooter, sedan or SUV. Keep the upper-left sky clear for the estimated total. Vehicle thumbnails, app icons and artwork are local assets.
- The calculator, ride history, trends and stations have separate hash routes. Wide screens use two columns; phones put the illustration first, use cards for saved rides and show a bottom shortcut until the cost breakdown enters view.
- Use the color and spacing variables in `style.css` for both light and dark mode. Preserve focus indicators, reduced motion and native dialogs. Fix overflow at the source instead of hiding it on the body.
- Check 320, 360, 390 and 412 CSS pixels, tablet layouts and a desktop viewport. Test the saved-ride actions, split options, long names and the on-screen keyboard.

## Where to work

| Module | Responsibility |
| --- | --- |
| `index.html`, `style.css` | Semantic pages, responsive layout, form controls and dialogs |
| `app.js`, `interface.js` | Calculator state, garage, navigation, icons and user interactions |
| `trip.js`, `test/trip.test.js` | Cost and unit calculations, calendar windows and regression tests |
| `rates.js`, `regions.js` | Regional reference prices, location selection, saved rates and pump comparisons |
| `journal.js`, `trends.js` | Ride editing, receipts, CSV and lazily loaded Chart.js trends |
| `preferences.js` | Storage, formatting and feedback |
| `public/`, `vite.config.js` | Artwork, manifest, service worker and versioned production asset list |

## Data and offline behavior

- The regional table and `api/fuel-price.js` are **planning estimates, not live pump data**. Presets work locally. Other locations may request an estimate from the Vercel function. A static preview may not serve that function. Leave unavailable rates editable rather than implying a verified price.
- GPS and IP lookup are opt-in. The Stations page opens Google Maps searches and compares user-entered pump quotes, not invented station data. External lookups, Maps and WhatsApp need connectivity.
- Keep existing `fuelflow_` storage keys and legacy ride fields readable. Do not combine currencies into one spending total. Normalize distance when aggregating rides. Display units and pump billing units are independent: US liquid fuel rates use US gallons, other liquid fuels use litres, CNG uses kg and electricity uses kWh.
- A trip stores the combined distance of both legs, if applicable. Extras are added once. In driver-pays mode the driver pays fuel and the other riders split the extras.
- The production worker precaches the built files, including the font, charts and vehicle artwork. A successful initial online installation is required. Keep root and `public/` manifest and worker copies aligned. Never clear unrelated caches or saved data.

## Run and verify

Reuse an existing dependency tree when possible. For a fresh checkout, install the locked dependencies with `npm ci`.

```sh
npm run dev
npm test
npm run build
npm run preview
```

Use the production preview to test offline support. The development server intentionally does not register the worker.

- [Repository](https://github.com/S0u1k/petrol-ride-cost-calculator)
- [Public site](https://petrol-ride-cost-calculator.vercel.app)
