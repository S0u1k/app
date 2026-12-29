import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../models/fuel_data.dart';
import '../services/native_bridge.dart';
import '../widgets/glass_widgets.dart';

/* ============================================================================
   HISTORY SCREEN
   ============================================================================ */
class HistoryScreen extends StatefulWidget {
  final AppPalette palette;
  final GlassSettings glass;
  final List<SavedRide> rides;
  final String distanceUnit;
  final String currency;
  final ValueChanged<SavedRide> onDeleteRide;
  final ValueChanged<SavedRide> onUpdateRide;
  final VoidCallback onClearAll;

  const HistoryScreen({
    super.key,
    required this.palette,
    required this.glass,
    required this.rides,
    required this.distanceUnit,
    required this.currency,
    required this.onDeleteRide,
    required this.onUpdateRide,
    required this.onClearAll,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _query = '';
  String _fuelFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final totalKm = widget.rides.fold<double>(0, (s, r) => s + r.distanceKm);
    final distFactor = widget.distanceUnit == 'miles' ? 1 / kmPerMile : 1.0;
    final distLabel = widget.distanceUnit == 'miles' ? 'mi' : 'km';

    final spentByCur = <String, int>{};
    for (final r in widget.rides) {
      spentByCur[r.currency] = (spentByCur[r.currency] ?? 0) + (r.totalCost * 100).round();
    }
    if (spentByCur.isEmpty) spentByCur[widget.currency] = 0;

    final filtered = widget.rides.where((r) {
      if (_fuelFilter != 'all' && r.fuelType != _fuelFilter) return false;
      if (_query.trim().isEmpty) return true;
      final q = _query.trim().toLowerCase();
      return '${r.vehicleName} ${r.location} ${fuelNames[r.fuelType] ?? ''}'.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Ride history.', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: p.ink, letterSpacing: -0.9)),
            ),
            if (widget.rides.isNotEmpty)
              TextButton.icon(
                onPressed: widget.onClearAll,
                icon: Icon(Icons.delete_outline_rounded, size: 17, color: p.danger),
                label: Text('Clear all', style: TextStyle(color: p.danger, fontWeight: FontWeight.w700)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _KpiGlass(palette: p, glass: widget.glass, value: '${widget.rides.length}', label: 'Saved rides')),
            const SizedBox(width: 8),
            Expanded(child: _KpiGlass(palette: p, glass: widget.glass, value: '${formatCleanNumber(totalKm * distFactor)} $distLabel', label: 'Distance')),
            const SizedBox(width: 8),
            Expanded(
              child: _KpiGlass(
                palette: p,
                glass: widget.glass,
                value: spentByCur.entries.map((e) => formatMoney(e.value / 100, e.key)).join('\n'),
                label: 'Total spent',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        GlassCard(
          palette: p,
          glass: widget.glass,
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: p.fieldBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.glassBorder),
                ),
                child: TextField(
                  style: TextStyle(fontSize: 14, color: p.ink, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    icon: Icon(Icons.search_rounded, size: 18, color: p.faded),
                    hintText: 'Search vehicle or city…',
                    hintStyle: TextStyle(color: p.faded),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final entry in const [
                      ('all', 'All'),
                      ('petrol', 'Petrol'),
                      ('speed', 'Premium'),
                      ('diesel', 'Diesel'),
                      ('cng', 'CNG'),
                      ('ev', 'EV'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: ChoiceChip(
                          label: Text(entry.$2),
                          selected: _fuelFilter == entry.$1,
                          selectedColor: p.accent,
                          backgroundColor: p.fieldBg,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _fuelFilter == entry.$1 ? Colors.white : p.muted,
                          ),
                          side: BorderSide(color: _fuelFilter == entry.$1 ? Colors.transparent : p.glassBorder),
                          shape: const StadiumBorder(),
                          showCheckmark: false,
                          onSelected: (_) {
                            triggerHaptic(widget.glass.haptics);
                            setState(() => _fuelFilter = entry.$1);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          GlassCard(
            palette: p,
            glass: widget.glass,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 38),
            child: Column(
              children: [
                Icon(widget.rides.isEmpty ? Icons.receipt_long_rounded : Icons.search_off_rounded, size: 42, color: p.teal),
                const SizedBox(height: 10),
                Text(
                  widget.rides.isEmpty ? 'No saved rides yet' : 'No matching rides',
                  style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: p.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.rides.isEmpty ? 'Save a ride in the Ride tab to keep it on this device.' : 'Try another search or fuel filter.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: p.muted),
                ),
              ],
            ),
          )
        else
          ...filtered.map((ride) {
            final u = unitSpecFor(distanceUnit: ride.distanceUnit, fuelType: ride.fuelType, currency: ride.currency);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                palette: p,
                glass: widget.glass,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(ride.vehicleName, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.ink)),
                              Text(
                                '${formatDateTimeShort(ride.createdAt)} · ${ride.location}',
                                style: TextStyle(fontSize: 12, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.edit_rounded, size: 18, color: p.ink),
                          style: IconButton.styleFrom(backgroundColor: p.fieldBg),
                          onPressed: () => _openEditRide(ride),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: Icon(Icons.delete_outline_rounded, size: 18, color: p.danger),
                          style: IconButton.styleFrom(backgroundColor: p.fieldBg),
                          onPressed: () {
                            triggerHaptic(widget.glass.haptics);
                            widget.onDeleteRide(ride);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _MiniStat(palette: p, label: 'Distance', value: '${formatCleanNumber(ride.distance)} ${u.distance}${ride.roundTrip ? ' (RT)' : ''}')),
                        Expanded(child: _MiniStat(palette: p, label: 'Mileage', value: '${formatCleanNumber(ride.mileage)} ${u.mileage}')),
                        Expanded(child: _MiniStat(palette: p, label: 'Total', value: formatMoney(ride.totalCost, ride.currency), highlight: true)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ride.passengers > 1
                          ? '${fuelNames[ride.fuelType]} · ${formatMoney(ride.perPersonCost, ride.currency)} each (${ride.passengers} riders)'
                          : '${fuelNames[ride.fuelType]} · ${formatMoney(ride.price, ride.currency)}/${u.rate} · Solo',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.muted),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  void _openEditRide(SavedRide ride) {
    final p = widget.palette;
    final nameCtrl = TextEditingController(text: ride.vehicleName);
    final distCtrl = TextEditingController(text: formatCleanNumber(ride.distance));
    final milCtrl = TextEditingController(text: formatCleanNumber(ride.mileage));
    final priceCtrl = TextEditingController(text: ride.price.toStringAsFixed(2));
    final extraCtrl = TextEditingController(text: formatCleanNumber(ride.additionalCost));
    final passCtrl = TextEditingController(text: '${ride.passengers}');

    showGlassSheet(
      context: context,
      palette: p,
      glass: widget.glass,
      title: 'Edit ride',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SimpleField(palette: p, label: 'Vehicle name', controller: nameCtrl),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _SimpleField(palette: p, label: 'Distance', controller: distCtrl, numeric: true)),
            const SizedBox(width: 10),
            Expanded(child: _SimpleField(palette: p, label: 'Mileage', controller: milCtrl, numeric: true)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _SimpleField(palette: p, label: 'Fuel price', controller: priceCtrl, numeric: true)),
            const SizedBox(width: 10),
            Expanded(child: _SimpleField(palette: p, label: 'Extra costs', controller: extraCtrl, numeric: true)),
          ]),
          const SizedBox(height: 10),
          _SimpleField(palette: p, label: 'Riders (1–20)', controller: passCtrl, numeric: true),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: GlassPillButton(palette: p, label: 'Cancel', onPressed: () => Navigator.of(context).pop())),
            const SizedBox(width: 10),
            Expanded(
              child: GlassPillButton(
                palette: p,
                label: 'Update ride',
                primary: true,
                onPressed: () {
                  final d = safeDouble(distCtrl.text);
                  final m = safeDouble(milCtrl.text);
                  final pr = safeDouble(priceCtrl.text);
                  final ex = safeDouble(extraCtrl.text);
                  final ps = clampInt(int.tryParse(passCtrl.text.trim()) ?? 1, 1, 20);
                  final calc = calculateRideTotals(
                    distance: d,
                    mileage: m,
                    price: pr,
                    additionalCost: ex,
                    passengers: ps,
                    splitMode: ride.splitMode,
                    distanceUnit: ride.distanceUnit,
                    fuelType: ride.fuelType,
                    currency: ride.currency,
                  );
                  if (calc == null || nameCtrl.text.trim().isEmpty) return;
                  widget.onUpdateRide(SavedRide(
                    id: ride.id,
                    createdAt: ride.createdAt,
                    vehicleName: nameCtrl.text.trim(),
                    location: ride.location,
                    fuelType: ride.fuelType,
                    roundTrip: ride.roundTrip,
                    distance: d,
                    distanceUnit: ride.distanceUnit,
                    mileage: m,
                    price: pr,
                    additionalCost: ex,
                    currency: ride.currency,
                    passengers: ps,
                    splitMode: ride.splitMode,
                    totalCost: calc.totalCost,
                    fuelCost: calc.fuelCost,
                    fuelNeeded: calc.fuelNeeded,
                    perPersonCost: calc.perPersonCost,
                  ));
                  Navigator.of(context).pop();
                },
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

/* ============================================================================
   TRENDS SCREEN
   ============================================================================ */
class TrendsScreen extends StatefulWidget {
  final AppPalette palette;
  final GlassSettings glass;
  final String city;
  final String currency;
  final String fuelType;
  final String distanceUnit;
  final List<PriceSnapshot> snapshots;
  final List<SavedRide> rides;

  const TrendsScreen({
    super.key,
    required this.palette,
    required this.glass,
    required this.city,
    required this.currency,
    required this.fuelType,
    required this.distanceUnit,
    required this.snapshots,
    required this.rides,
  });

  @override
  State<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState extends State<TrendsScreen> {
  bool _showPrices = true;
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final u = unitSpecFor(distanceUnit: widget.distanceUnit, fuelType: widget.fuelType, currency: widget.currency);
    final unitSuffix = _showPrices ? '/${u.rate}' : '';
    final cutoff = DateTime.now().subtract(Duration(days: _days - 1));
    final firstKey = dayKeyOf(cutoff);
    final lastKey = dayKeyOf();

    final points = <TrendPoint>[];
    if (_showPrices) {
      final rows = widget.snapshots
          .where((s) =>
              s.cityKey == widget.city.toUpperCase() &&
              s.fuelType == widget.fuelType &&
              s.currency == widget.currency &&
              s.date.compareTo(firstKey) >= 0 &&
              s.date.compareTo(lastKey) <= 0)
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      for (final r in rows) {
        points.add(TrendPoint(r.date.substring(5), r.price));
      }
    } else {
      final byDay = <String, int>{};
      for (final ride in widget.rides) {
        if (ride.currency != widget.currency) continue;
        final key = dayKeyOf(DateTime.fromMillisecondsSinceEpoch(ride.createdAt));
        if (key.compareTo(firstKey) >= 0 && key.compareTo(lastKey) <= 0) {
          byDay[key] = (byDay[key] ?? 0) + (ride.totalCost * 100).round();
        }
      }
      final keys = byDay.keys.toList()..sort();
      for (final k in keys) {
        points.add(TrendPoint(k.substring(5), byDay[k]! / 100));
      }
    }

    final vals = points.map((e) => e.value).toList();
    final low = vals.isEmpty ? 0.0 : vals.reduce(math.min);
    final high = vals.isEmpty ? 0.0 : vals.reduce(math.max);
    final avg = vals.isEmpty ? 0.0 : vals.reduce((a, b) => a + b) / vals.length;
    final total = vals.fold<double>(0, (s, v) => s + v);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        Text('Trends.', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: p.ink, letterSpacing: -0.9)),
        const SizedBox(height: 12),
        GlassCard(
          palette: p,
          glass: widget.glass,
          radius: 999,
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              _PillSwitch(palette: p, label: 'Fuel prices', active: _showPrices, onTap: () => setState(() => _showPrices = true)),
              _PillSwitch(palette: p, label: 'Ride costs', active: !_showPrices, onTap: () => setState(() => _showPrices = false)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassCard(
          palette: p,
          glass: widget.glass,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_showPrices ? 'Fuel price history' : 'Daily ride costs', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.ink)),
                        Text(
                          _showPrices ? '${widget.city} · ${fuelNames[widget.fuelType]}' : 'All locations · ${widget.currency}',
                          style: TextStyle(fontSize: 12, color: p.muted),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [7, 30, 90].map((d) {
                      final active = _days == d;
                      return GestureDetector(
                        onTap: () {
                          triggerHaptic(widget.glass.haptics);
                          setState(() => _days = d);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(left: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: active ? p.accent : p.fieldBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${d}D',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: active ? Colors.white : p.muted),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (points.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Column(
                    children: [
                      Icon(Icons.show_chart_rounded, size: 42, color: p.teal),
                      const SizedBox(height: 8),
                      Text(
                        'No ${_showPrices ? 'rates' : 'rides'} in the last $_days days',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: p.ink),
                      ),
                    ],
                  ),
                )
              else ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: p.tealSoft, borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      Text(
                        '${formatMoney(_showPrices ? vals.last : total, widget.currency)}$unitSuffix',
                        style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: p.teal),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _showPrices ? '${points.length} day(s) tracked' : 'Total over last $_days days',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.muted),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _StatPill(palette: p, label: 'Low', value: '${formatMoney(low, widget.currency)}$unitSuffix')),
                    const SizedBox(width: 8),
                    Expanded(child: _StatPill(palette: p, label: 'Average', value: '${formatMoney(avg, widget.currency)}$unitSuffix')),
                    const SizedBox(width: 8),
                    Expanded(child: _StatPill(palette: p, label: 'High', value: '${formatMoney(high, widget.currency)}$unitSuffix')),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 220,
                  child: CustomPaint(
                    painter: TrendChartPainter(
                      points: points,
                      lineColor: _showPrices ? p.teal : p.accent,
                      gridColor: p.glassBorder,
                      labelColor: p.muted,
                      dotFill: p.cardBase,
                      beginAtZero: !_showPrices,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/* ============================================================================
   STATIONS SCREEN
   ============================================================================ */
class StationsScreen extends StatefulWidget {
  final AppPalette palette;
  final GlassSettings glass;
  final String city;
  final String currency;
  final String fuelType;
  final String distanceUnit;
  final List<StationQuote> quotes;
  final void Function(String name, double price) onAddQuote;
  final ValueChanged<StationQuote> onDeleteQuote;
  final ValueChanged<StationQuote> onUseQuote;

  const StationsScreen({
    super.key,
    required this.palette,
    required this.glass,
    required this.city,
    required this.currency,
    required this.fuelType,
    required this.distanceUnit,
    required this.quotes,
    required this.onAddQuote,
    required this.onDeleteQuote,
    required this.onUseQuote,
  });

  @override
  State<StationsScreen> createState() => _StationsScreenState();
}

class _StationsScreenState extends State<StationsScreen> {
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final ev = widget.fuelType == 'ev';
    final typeLabel = ev ? 'EV charging station' : (widget.fuelType == 'cng' ? 'CNG station' : 'petrol pump');
    final brands = widget.currency == 'INR'
        ? (ev ? ['Tata Power', 'ChargeZone', 'Statiq'] : ['IndianOil', 'Bharat Petroleum', 'HP', 'Reliance'])
        : <String>[];
    final unit = unitSpecFor(distanceUnit: widget.distanceUnit, fuelType: widget.fuelType, currency: widget.currency).rate;
    final matches = widget.quotes
        .where((q) => q.cityKey == widget.city.toUpperCase() && q.fuel == widget.fuelType && q.currency == widget.currency)
        .toList()
      ..sort((a, b) => a.price.compareTo(b.price));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        Text('Fuel stations.', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: p.ink, letterSpacing: -0.9)),
        const SizedBox(height: 12),
        GlassCard(
          palette: p,
          glass: widget.glass,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Stations in ${widget.city}', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.ink)),
              const SizedBox(height: 4),
              Text('Opens Google Maps for live station directions.', style: TextStyle(fontSize: 12.5, color: p.muted)),
              const SizedBox(height: 12),
              for (final brand in ['', ...brands])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        triggerHaptic(widget.glass.haptics);
                        final q = '$brand $typeLabel near ${widget.city}'.trim();
                        NativeBridge.openUrl('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(q)}');
                      },
                      child: Ink(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: brand.isEmpty ? p.tealSoft : p.fieldBg,
                          border: Border.all(color: p.glassBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(brand.isEmpty ? Icons.navigation_rounded : Icons.local_gas_station_rounded, size: 18, color: brand.isEmpty ? p.teal : p.ink),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                brand.isEmpty ? 'All ${typeLabel}s' : brand,
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: brand.isEmpty ? p.teal : p.ink),
                              ),
                            ),
                            Icon(Icons.open_in_new_rounded, size: 17, color: brand.isEmpty ? p.teal : p.muted),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassCard(
          palette: p,
          glass: widget.glass,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Compare pump prices', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.ink)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(flex: 3, child: _SimpleField(palette: p, label: 'Station name', controller: _nameCtrl)),
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: _SimpleField(palette: p, label: 'Price (${currencySymbols[widget.currency]}/$unit)', controller: _priceCtrl, numeric: true)),
                ],
              ),
              const SizedBox(height: 12),
              GlassPillButton(
                palette: p,
                label: 'Record price',
                icon: Icons.add_rounded,
                primary: true,
                onPressed: () {
                  final name = _nameCtrl.text.trim();
                  final pr = safeDouble(_priceCtrl.text);
                  if (name.isEmpty || pr <= 0) return;
                  triggerHaptic(widget.glass.haptics, true);
                  widget.onAddQuote(name, pr);
                  _nameCtrl.clear();
                  _priceCtrl.clear();
                },
              ),
              if (matches.isNotEmpty) ...[
                const SizedBox(height: 14),
                ...List.generate(matches.length, (i) {
                  final q = matches[i];
                  return Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: p.fieldBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.glassBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(child: Text(q.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: p.ink))),
                                  if (i == 0 && matches.length > 1) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(color: p.tealSoft, borderRadius: BorderRadius.circular(999)),
                                      child: Text('Lowest', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: p.teal)),
                                    ),
                                  ],
                                ],
                              ),
                              Text(formatShortDate(q.dateMs), style: TextStyle(fontSize: 11.5, color: p.muted)),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => widget.onUseQuote(q),
                          child: Text(
                            'Use ${formatMoney(q.price, q.currency)}',
                            style: TextStyle(fontWeight: FontWeight.w800, color: p.accentText, fontSize: 12.5),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete_outline_rounded, size: 18, color: p.danger),
                          onPressed: () => widget.onDeleteQuote(q),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/* ============================================================================
   GLASS STUDIO & SETTINGS SCREEN
   ============================================================================ */
class GlassStudioScreen extends StatelessWidget {
  final AppPalette palette;
  final GlassSettings glass;
  final String distanceUnit;
  final ValueChanged<GlassSettings> onGlassChanged;
  final VoidCallback onToggleUnits;
  final VoidCallback onResetLook;

  const GlassStudioScreen({
    super.key,
    required this.palette,
    required this.glass,
    required this.distanceUnit,
    required this.onGlassChanged,
    required this.onToggleUnits,
    required this.onResetLook,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final pct = (glass.opacity * 100).round();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Glass studio.', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: p.ink, letterSpacing: -0.9)),
            ),
            TextButton.icon(
              onPressed: onResetLook,
              icon: Icon(Icons.refresh_rounded, size: 17, color: p.muted),
              label: Text('Default', style: TextStyle(color: p.muted, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Live Glass Filter Preview Stage
        Container(
          height: 176,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: p.glassBorder, width: 1.2),
            gradient: const LinearGradient(
              colors: [Color(0xFF1EBCA9), Color(0xFF4CA5E4), Color(0xFFFF864C)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(27),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(top: -18, left: 28, child: _BrightOrb(color: const Color(0xFF1CE2C6), size: 120)),
                Positioned(bottom: -30, right: 20, child: _BrightOrb(color: const Color(0xFFFF7A36), size: 140)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: glass.blur, sigmaY: glass.blur),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          color: p.cardBase.withValues(alpha: glass.opacity),
                          border: Border.all(color: p.glassBorder, width: 1.2),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: p.accentSoft, borderRadius: BorderRadius.circular(999)),
                              child: Text('Live Glass Filter', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: p.accentText)),
                            ),
                            const SizedBox(height: 8),
                            Text('Native Android Frosted Glass', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.ink)),
                            const SizedBox(height: 4),
                            Text('Blur ${glass.blur.round()}px  ·  Opacity $pct%', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.muted)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        GlassCard(
          palette: p,
          glass: glass,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Glass filter', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.ink)),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final preset in const [
                    ('crystal', 'Crystal', 12.0, 0.46),
                    ('frosted', 'Frosted', 22.0, 0.68),
                    ('ultra', 'Ultra', 32.0, 0.80),
                  ])
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: preset.$1 == 'ultra' ? 0 : 8),
                        child: _PillSwitch(
                          palette: p,
                          label: preset.$2,
                          active: glass.preset == preset.$1,
                          onTap: () {
                            triggerHaptic(glass.haptics);
                            onGlassChanged(glass.copyWith(preset: preset.$1, blur: preset.$3, opacity: preset.$4));
                          },
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Backdrop blur', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.ink)),
                  Text('${glass.blur.round()}px', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.accentText)),
                ],
              ),
              Slider(
                value: glass.blur,
                min: 0,
                max: 36,
                activeColor: p.accent,
                onChanged: (v) => onGlassChanged(glass.copyWith(preset: 'custom', blur: v)),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Surface opacity', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.ink)),
                  Text('$pct%', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.accentText)),
                ],
              ),
              Slider(
                value: glass.opacity,
                min: 0.32,
                max: 0.92,
                activeColor: p.accent,
                onChanged: (v) => onGlassChanged(glass.copyWith(preset: 'custom', opacity: v)),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _PillSwitch(
                      palette: p,
                      label: 'Light glass',
                      active: !glass.darkMode,
                      onTap: () {
                        triggerHaptic(glass.haptics);
                        onGlassChanged(glass.copyWith(darkMode: false));
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PillSwitch(
                      palette: p,
                      label: 'Dark glass',
                      active: glass.darkMode,
                      onTap: () {
                        triggerHaptic(glass.haptics);
                        onGlassChanged(glass.copyWith(darkMode: true));
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text('Accent color', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.ink)),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final sw in const [
                    ('coral', 'Coral', Color(0xFFF45A22)),
                    ('teal', 'Teal', Color(0xFF0F8D82)),
                    ('emerald', 'Emerald', Color(0xFF1B8A5A)),
                    ('ocean', 'Ocean', Color(0xFF1B72B8)),
                  ])
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          triggerHaptic(glass.haptics);
                          onGlassChanged(glass.copyWith(accent: sw.$1));
                        },
                        child: Container(
                          margin: EdgeInsets.only(right: sw.$1 == 'ocean' ? 0 : 6),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: p.fieldBg,
                            border: Border.all(
                              color: glass.accent == sw.$1 ? sw.$3 : p.glassBorder,
                              width: glass.accent == sw.$1 ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(width: 22, height: 22, decoration: BoxDecoration(color: sw.$3, shape: BoxShape.circle)),
                              const SizedBox(height: 4),
                              Text(sw.$2, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.ink)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassCard(
          palette: p,
          glass: glass,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('App preferences', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.ink)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Distance units', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.ink)),
                        Text('Switch between km/L and mi/MPG', style: TextStyle(fontSize: 12, color: p.muted)),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: onToggleUnits,
                    style: TextButton.styleFrom(backgroundColor: p.accentSoft, shape: const StadiumBorder()),
                    child: Text(
                      distanceUnit == 'miles' ? 'mi / MPG' : 'km / km/L',
                      style: TextStyle(fontWeight: FontWeight.w800, color: p.accentText),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Touch haptics', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.ink)),
                subtitle: Text('Subtle native Android vibration feedback', style: TextStyle(fontSize: 12, color: p.muted)),
                value: glass.haptics,
                activeThumbColor: p.accent,
                onChanged: (v) {
                  if (v) triggerHaptic(true, true);
                  onGlassChanged(glass.copyWith(haptics: v));
                },
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: p.fieldBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: p.glassBorder)),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset('assets/images/icon-192.png', width: 42, height: 42),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('FuelFlow Glass · Native Android', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: p.ink)),
                          Text('Built with Flutter · 100% offline capable', style: TextStyle(fontSize: 11.5, color: p.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/* Shared tiny helpers */
class _KpiGlass extends StatelessWidget {
  final AppPalette palette;
  final GlassSettings glass;
  final String value;
  final String label;

  const _KpiGlass({required this.palette, required this.glass, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      palette: palette,
      glass: glass,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      radius: 20,
      child: Column(
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: palette.teal),
          ),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: palette.muted)),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final String value;
  final bool highlight;

  const _MiniStat({required this.palette, required this.label, required this.value, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: palette.muted)),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: highlight ? palette.teal : palette.ink),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final String value;

  const _StatPill({required this.palette, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(color: palette.fieldBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: palette.glassBorder)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: palette.muted)),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.ink)),
        ],
      ),
    );
  }
}

class _PillSwitch extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _PillSwitch({required this.palette, required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: active ? palette.cardBase.withValues(alpha: palette.dark ? 0.85 : 0.94) : Colors.transparent,
          border: active ? Border.all(color: palette.glassBorder) : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(fontSize: 13, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: active ? palette.ink : palette.muted),
          ),
        ),
      ),
    );
  }
}

class _BrightOrb extends StatelessWidget {
  final Color color;
  final double size;

  const _BrightOrb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _SimpleField extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final TextEditingController controller;
  final bool numeric;

  const _SimpleField({required this.palette, required this.label, required this.controller, this.numeric = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.ink)),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: palette.fieldBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.glassBorder),
          ),
          child: TextField(
            controller: controller,
            keyboardType: numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: palette.ink),
            decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.symmetric(vertical: 12)),
          ),
        ),
      ],
    );
  }
}
