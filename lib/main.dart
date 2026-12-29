import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'models/fuel_data.dart';
import 'screens/calculator_screen.dart';
import 'screens/secondary_screens.dart';
import 'services/native_bridge.dart';
import 'widgets/glass_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const FuelFlowApp());
}

class FuelFlowApp extends StatefulWidget {
  const FuelFlowApp({super.key});

  @override
  State<FuelFlowApp> createState() => _FuelFlowAppState();
}

class _FuelFlowAppState extends State<FuelFlowApp> {
  final GlobalKey<ScaffoldMessengerState> _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();

  int _tab = 0;
  bool _loaded = false;

  GlassSettings _glass = const GlassSettings();
  List<VehiclePreset> _garage = List<VehiclePreset>.from(kDefaultVehicles);
  VehiclePreset _vehicle = kDefaultVehicles.first;
  List<SavedRide> _rides = [];
  List<StationQuote> _quotes = [];
  List<PriceSnapshot> _snapshots = [];
  Map<String, Map<String, double>> _overrides = {};
  final Map<String, Map<String, double>> _cachedRemote = {};

  String _city = 'Kolkata';
  String _stateName = 'West Bengal';
  String _currency = 'INR';
  String _fuelType = 'petrol';
  String _distanceUnit = 'km';
  bool _roundTrip = false;
  double _distanceKm = 50;
  double _efficiencyKmL = 45;
  double _fuelPrice = 113.51;
  String _priceSource = 'Regional estimate';
  double _extraCost = 0;
  int _passengers = 1;
  String _splitMode = 'equal';

  @override
  void initState() {
    super.initState();
    _loadPersistentState();
  }

  Future<void> _loadPersistentState() async {
    final data = await NativeBridge.loadStore();
    if (!mounted) return;
    setState(() {
      if (data['glass'] is Map<String, dynamic>) {
        _glass = GlassSettings.fromJson(data['glass'] as Map<String, dynamic>);
      }
      if (data['garage'] is List && (data['garage'] as List).isNotEmpty) {
        _garage = (data['garage'] as List)
            .whereType<Map<String, dynamic>>()
            .map(VehiclePreset.fromJson)
            .toList();
        _vehicle = _garage.first;
        _efficiencyKmL = _vehicle.mileageKmL;
      }
      if (data['rides'] is List) {
        _rides = (data['rides'] as List)
            .whereType<Map<String, dynamic>>()
            .map(SavedRide.fromJson)
            .toList();
      }
      if (data['quotes'] is List) {
        _quotes = (data['quotes'] as List)
            .whereType<Map<String, dynamic>>()
            .map(StationQuote.fromJson)
            .toList();
      }
      if (data['snapshots'] is List) {
        _snapshots = (data['snapshots'] as List)
            .whereType<Map<String, dynamic>>()
            .map(PriceSnapshot.fromJson)
            .toList();
      }
      if (data['overrides'] is Map) {
        _overrides = (data['overrides'] as Map).map((k, v) => MapEntry(
              k.toString(),
              (v as Map).map((fk, fv) => MapEntry(fk.toString(), (fv as num).toDouble())),
            ));
      }
      if (data['city'] is String) _city = data['city'] as String;
      if (data['stateName'] is String) _stateName = data['stateName'] as String;
      if (data['currency'] is String) _currency = data['currency'] as String;
      if (data['distanceUnit'] is String) _distanceUnit = data['distanceUnit'] as String;
      _applyRate();
      _loaded = true;
    });
  }

  Future<void> _persist() async {
    await NativeBridge.saveStore({
      'glass': _glass.toJson(),
      'garage': _garage.map((v) => v.toJson()).toList(),
      'rides': _rides.map((r) => r.toJson()).toList(),
      'quotes': _quotes.map((q) => q.toJson()).toList(),
      'snapshots': _snapshots.map((s) => s.toJson()).toList(),
      'overrides': _overrides,
      'city': _city,
      'stateName': _stateName,
      'currency': _currency,
      'distanceUnit': _distanceUnit,
    });
  }

  String get _rateKey => '${_city.toUpperCase()}:$_currency';

  void _applyRate({bool explicit = false}) {
    final custom = _overrides[_rateKey]?[_fuelType];
    if (custom != null && custom > 0) {
      _fuelPrice = custom;
      _priceSource = 'Saved rate';
    } else {
      final reg = findRegionByQuery(_city);
      if (reg != null && reg.currency == _currency) {
        _fuelPrice = reg.priceFor(_fuelType) ?? 0;
        _priceSource = 'Regional estimate';
      } else if (_cachedRemote[_city.toUpperCase()]?[_fuelType] != null && _currency == 'INR') {
        _fuelPrice = _cachedRemote[_city.toUpperCase()]![_fuelType]!;
        _priceSource = 'Cached estimate';
      } else {
        _fuelPrice = 0;
        _priceSource = 'Enter a price';
      }
    }
    if (_fuelPrice > 0) _recordSnapshot(_fuelPrice, explicit: explicit);
  }

  void _recordSnapshot(double price, {bool explicit = false}) {
    final today = dayKeyOf();
    final cityKey = _city.toUpperCase();
    final existingIdx = _snapshots.indexWhere(
      (s) => s.date == today && s.cityKey == cityKey && s.fuelType == _fuelType && s.currency == _currency,
    );
    if (existingIdx >= 0 && !explicit) return;
    final entry = PriceSnapshot(
      date: today,
      price: price,
      cityKey: cityKey,
      fuelType: _fuelType,
      currency: _currency,
    );
    if (existingIdx >= 0) {
      _snapshots[existingIdx] = entry;
    } else {
      _snapshots.add(entry);
    }
  }

  void _snack(String msg, {String? actionLabel, VoidCallback? onAction}) {
    _messengerKey.currentState?.clearSnackBars();
    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        action: actionLabel != null && onAction != null
            ? SnackBarAction(label: actionLabel, onPressed: onAction)
            : null,
      ),
    );
  }

  void _openLocationSheet(BuildContext ctx, AppPalette p) {
    final customCtrl = TextEditingController();
    String selectedKey = findRegionByQuery(_city)?.key ?? 'KOLKATA';
    String selectedCurrency = _currency;

    showGlassSheet(
      context: ctx,
      palette: p,
      glass: _glass,
      title: 'Fuel location',
      child: StatefulBuilder(
        builder: (sheetCtx, setSheet) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Currently $_city · $_currency', style: TextStyle(fontSize: 13, color: p.muted)),
              const SizedBox(height: 12),
              Text('Choose region', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: p.fieldBg,
                  border: Border.all(color: p.glassBorder),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedKey,
                    isExpanded: true,
                    dropdownColor: p.cardBase,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.ink),
                    items: kRegions
                        .map((r) => DropdownMenuItem(value: r.key, child: Text('${r.name} (${r.state})')))
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      final reg = kRegions.firstWhere((r) => r.key == v);
                      setSheet(() {
                        selectedKey = v;
                        selectedCurrency = reg.currency;
                        customCtrl.clear();
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text('Or enter a city or 6-digit Indian PIN', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: p.fieldBg,
                  border: Border.all(color: p.glassBorder),
                ),
                child: TextField(
                  controller: customCtrl,
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: p.ink),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'e.g. Howrah or 700001',
                    hintStyle: TextStyle(color: p.faded),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text('Currency', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: p.fieldBg,
                  border: Border.all(color: p.glassBorder),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedCurrency,
                    isExpanded: true,
                    dropdownColor: p.cardBase,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.ink),
                    items: currencySymbols.entries
                        .map((e) => DropdownMenuItem(value: e.key, child: Text('${e.value} (${e.key})')))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheet(() => selectedCurrency = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              GlassPillButton(
                palette: p,
                label: 'Apply location',
                icon: Icons.check_rounded,
                primary: true,
                onPressed: () async {
                  final raw = customCtrl.text.trim();
                  final query = raw.isNotEmpty ? raw : selectedKey;
                  final matched = findRegionByQuery(query);
                  Navigator.of(sheetCtx).pop();
                  Map<String, double>? remotePrices;
                  if (matched == null && selectedCurrency == 'INR') {
                    remotePrices = await NativeBridge.fetchOnlineEstimate(query);
                  }
                  if (!mounted) return;
                  setState(() {
                    if (matched != null) {
                      _city = RegExp(r'^\d{6}$').hasMatch(raw) ? raw : matched.name;
                      _stateName = matched.state;
                    } else {
                      _city = query;
                      _stateName = '';
                      if (remotePrices != null) _cachedRemote[_city.toUpperCase()] = remotePrices;
                    }
                    if (_currency != selectedCurrency) _extraCost = 0;
                    _currency = selectedCurrency;
                    _applyRate();
                  });
                  _persist();
                  triggerHaptic(_glass.haptics);
                  _snack('Location set to $_city.');
                },
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.from(_glass);
    SystemChrome.setSystemUIOverlayStyle(
      p.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FuelFlow Glass',
      navigatorKey: _navKey,
      scaffoldMessengerKey: _messengerKey,
      theme: ThemeData(
        useMaterial3: true,
        brightness: p.dark ? Brightness.dark : Brightness.light,
        colorSchemeSeed: p.accent,
        scaffoldBackgroundColor: Colors.transparent,
      ),
      home: Builder(
        builder: (homeCtx) => Scaffold(
          extendBody: true,
          backgroundColor: Colors.transparent,
          body: AmbientGlassBackground(
            palette: p,
            child: Stack(
              children: [
                Column(
                  children: [
                    // Frosted Glass Top App Bar
                    ClipRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: _glass.blur, sigmaY: _glass.blur),
                        child: Container(
                          color: p.cardBase.withValues(alpha: (_glass.opacity + 0.04).clamp(0.42, 0.90)),
                          child: SafeArea(
                            bottom: false,
                            child: Container(
                              height: 60,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                border: Border(bottom: BorderSide(color: p.glassBorder, width: 1)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: p.cardBase.withValues(alpha: 0.92),
                                      borderRadius: BorderRadius.circular(11),
                                      border: Border.all(color: p.glassBorder),
                                    ),
                                    child: Image.asset('assets/images/icon-192.png'),
                                  ),
                                  const SizedBox(width: 9),
                                  Text(
                                    'FuelFlow',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.6,
                                      color: p.ink,
                                    ),
                                  ),
                                  const Spacer(),
                                  GestureDetector(
                                    onTap: () => _openLocationSheet(homeCtx, p),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: p.fieldBg,
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: p.glassBorder),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.location_on_rounded, size: 15, color: p.accentText),
                                          const SizedBox(width: 4),
                                          ConstrainedBox(
                                            constraints: const BoxConstraints(maxWidth: 96),
                                            child: Text(
                                              _city,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink),
                                            ),
                                          ),
                                          Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: p.muted),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    onPressed: () {
                                      triggerHaptic(_glass.haptics);
                                      setState(() => _glass = _glass.copyWith(darkMode: !_glass.darkMode));
                                      _persist();
                                    },
                                    style: IconButton.styleFrom(
                                      backgroundColor: p.fieldBg,
                                      side: BorderSide(color: p.glassBorder),
                                    ),
                                    icon: Icon(
                                      p.dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                                      size: 19,
                                      color: p.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Active Tab Body
                    Expanded(
                      child: !_loaded
                          ? const Center(child: CircularProgressIndicator())
                          : IndexedStack(
                              index: _tab,
                              children: [
                                CalculatorScreen(
                                  palette: p,
                                  glass: _glass,
                                  garage: _garage,
                                  selectedVehicle: _vehicle,
                                  city: _city,
                                  stateName: _stateName,
                                  currency: _currency,
                                  fuelType: _fuelType,
                                  distanceUnit: _distanceUnit,
                                  roundTrip: _roundTrip,
                                  distanceKm: _distanceKm,
                                  efficiencyKmL: _efficiencyKmL,
                                  fuelPrice: _fuelPrice,
                                  priceSource: _priceSource,
                                  extraCost: _extraCost,
                                  passengers: _passengers,
                                  splitMode: _splitMode,
                                  overridesForCity: _overrides[_rateKey] ?? const {},
                                  onSelectVehicle: (v) {
                                    setState(() {
                                      _vehicle = v;
                                      _efficiencyKmL = v.mileageKmL;
                                      final targetFuel = v.defaultFuel;
                                      if (targetFuel != 'petrol' || _fuelType == 'ev' || _fuelType == 'cng') {
                                        _fuelType = targetFuel;
                                        _applyRate();
                                      }
                                    });
                                  },
                                  onAddVehicle: (name, type, mil) {
                                    final created = VehiclePreset(
                                      id: 'v_${DateTime.now().millisecondsSinceEpoch}',
                                      name: name,
                                      mileageKmL: mil,
                                      type: type,
                                    );
                                    setState(() {
                                      _garage = [..._garage, created];
                                      _vehicle = created;
                                      _efficiencyKmL = created.mileageKmL;
                                      final f = created.defaultFuel;
                                      if (f != 'petrol') {
                                        _fuelType = f;
                                        _applyRate();
                                      }
                                    });
                                    _persist();
                                    _snack('$name added to your garage.');
                                  },
                                  onRemoveVehicle: (v) {
                                    final prev = List<VehiclePreset>.from(_garage);
                                    setState(() {
                                      _garage = _garage.where((item) => item.id != v.id).toList();
                                      if (_vehicle.id == v.id) {
                                        _vehicle = _garage.first;
                                        _efficiencyKmL = _vehicle.mileageKmL;
                                      }
                                    });
                                    _persist();
                                    _snack(
                                      'Removed ${v.name}.',
                                      actionLabel: 'Undo',
                                      onAction: () {
                                        setState(() => _garage = prev);
                                        _persist();
                                      },
                                    );
                                  },
                                  onToggleRoundTrip: (rt) => setState(() => _roundTrip = rt),
                                  onDistanceKmChanged: (km) => setState(() => _distanceKm = km),
                                  onEfficiencyKmLChanged: (eff) => setState(() => _efficiencyKmL = eff),
                                  onFuelTypeChanged: (f) {
                                    setState(() {
                                      _fuelType = f;
                                      _applyRate();
                                    });
                                  },
                                  onFuelPriceChanged: (pr) {
                                    setState(() {
                                      _fuelPrice = pr;
                                      _priceSource = 'Your rate';
                                    });
                                  },
                                  onExtraCostChanged: (ex) => setState(() => _extraCost = ex),
                                  onPassengersChanged: (ps) => setState(() => _passengers = ps),
                                  onSplitModeChanged: (sm) => setState(() => _splitMode = sm),
                                  onToggleUnits: () {
                                    setState(() => _distanceUnit = _distanceUnit == 'km' ? 'miles' : 'km');
                                    _persist();
                                  },
                                  onReset: () {
                                    setState(() {
                                      _distanceKm = 0;
                                      _passengers = 1;
                                      _roundTrip = false;
                                      _extraCost = 0;
                                      _splitMode = 'equal';
                                      _efficiencyKmL = _vehicle.mileageKmL;
                                      _applyRate();
                                    });
                                  },
                                  onSaveCustomRate: () {
                                    setState(() {
                                      final cur = Map<String, double>.from(_overrides[_rateKey] ?? {});
                                      cur[_fuelType] = _fuelPrice;
                                      _overrides[_rateKey] = cur;
                                      _applyRate(explicit: true);
                                    });
                                    _persist();
                                    _snack('Fuel rate saved on this device.');
                                  },
                                  onSaveAllOverrides: (map) {
                                    setState(() {
                                      if (map == null) {
                                        _overrides.remove(_rateKey);
                                      } else {
                                        _overrides[_rateKey] = map;
                                      }
                                      _applyRate(explicit: true);
                                    });
                                    _persist();
                                    _snack(map == null ? 'Overrides cleared.' : 'Fuel rates saved.');
                                  },
                                  onSaveRide: () {
                                    final u = unitSpecFor(distanceUnit: _distanceUnit, fuelType: _fuelType, currency: _currency);
                                    final dist = _distanceKm * u.distanceFactor * (_roundTrip ? 2 : 1);
                                    final mil = _efficiencyKmL * u.mileageFactor;
                                    final calc = calculateRideTotals(
                                      distance: dist,
                                      mileage: mil,
                                      price: _fuelPrice,
                                      additionalCost: _extraCost,
                                      passengers: _passengers,
                                      splitMode: _splitMode,
                                      distanceUnit: _distanceUnit,
                                      fuelType: _fuelType,
                                      currency: _currency,
                                    );
                                    if (calc == null) return;
                                    final now = DateTime.now().millisecondsSinceEpoch;
                                    final ride = SavedRide(
                                      id: 'ride_$now',
                                      createdAt: now,
                                      vehicleName: _vehicle.name,
                                      location: _city,
                                      fuelType: _fuelType,
                                      roundTrip: _roundTrip,
                                      distance: dist,
                                      distanceUnit: _distanceUnit,
                                      mileage: mil,
                                      price: _fuelPrice,
                                      additionalCost: _extraCost,
                                      currency: _currency,
                                      passengers: _passengers,
                                      splitMode: _splitMode,
                                      totalCost: calc.totalCost,
                                      fuelCost: calc.fuelCost,
                                      fuelNeeded: calc.fuelNeeded,
                                      perPersonCost: calc.perPersonCost,
                                    );
                                    setState(() {
                                      _rides = [ride, ..._rides];
                                      _recordSnapshot(_fuelPrice, explicit: true);
                                    });
                                    _persist();
                                    _snack('Ride saved to history.');
                                  },
                                ),
                                HistoryScreen(
                                  palette: p,
                                  glass: _glass,
                                  rides: _rides,
                                  distanceUnit: _distanceUnit,
                                  currency: _currency,
                                  onDeleteRide: (r) {
                                    final prev = List<SavedRide>.from(_rides);
                                    setState(() => _rides = _rides.where((item) => item.id != r.id).toList());
                                    _persist();
                                    _snack(
                                      'Ride deleted.',
                                      actionLabel: 'Undo',
                                      onAction: () {
                                        setState(() => _rides = prev);
                                        _persist();
                                      },
                                    );
                                  },
                                  onUpdateRide: (updated) {
                                    setState(() {
                                      _rides = _rides.map((r) => r.id == updated.id ? updated : r).toList();
                                    });
                                    _persist();
                                    _snack('Ride updated.');
                                  },
                                  onClearAll: () {
                                    final prev = List<SavedRide>.from(_rides);
                                    setState(() => _rides = []);
                                    _persist();
                                    _snack(
                                      'History cleared.',
                                      actionLabel: 'Undo',
                                      onAction: () {
                                        setState(() => _rides = prev);
                                        _persist();
                                      },
                                    );
                                  },
                                ),
                                TrendsScreen(
                                  palette: p,
                                  glass: _glass,
                                  city: _city,
                                  currency: _currency,
                                  fuelType: _fuelType,
                                  distanceUnit: _distanceUnit,
                                  snapshots: _snapshots,
                                  rides: _rides,
                                ),
                                StationsScreen(
                                  palette: p,
                                  glass: _glass,
                                  city: _city,
                                  currency: _currency,
                                  fuelType: _fuelType,
                                  distanceUnit: _distanceUnit,
                                  quotes: _quotes,
                                  onAddQuote: (name, pr) {
                                    final entry = StationQuote(
                                      cityKey: _city.toUpperCase(),
                                      fuel: _fuelType,
                                      currency: _currency,
                                      name: name,
                                      price: pr,
                                      dateMs: DateTime.now().millisecondsSinceEpoch,
                                    );
                                    setState(() {
                                      _quotes = [
                                        ..._quotes.where((q) =>
                                            !(q.cityKey == entry.cityKey &&
                                                q.fuel == entry.fuel &&
                                                q.currency == entry.currency &&
                                                q.name.toLowerCase() == name.toLowerCase())),
                                        entry,
                                      ];
                                    });
                                    _persist();
                                    _snack('Pump price recorded.');
                                  },
                                  onDeleteQuote: (q) {
                                    final prev = List<StationQuote>.from(_quotes);
                                    setState(() => _quotes = _quotes.where((x) => x != q).toList());
                                    _persist();
                                    _snack(
                                      'Removed ${q.name}.',
                                      actionLabel: 'Undo',
                                      onAction: () {
                                        setState(() => _quotes = prev);
                                        _persist();
                                      },
                                    );
                                  },
                                  onUseQuote: (q) {
                                    setState(() {
                                      _fuelPrice = q.price;
                                      _priceSource = q.name;
                                      _tab = 0;
                                    });
                                    _snack('Using ${q.name} rate.');
                                  },
                                ),
                                GlassStudioScreen(
                                  palette: p,
                                  glass: _glass,
                                  distanceUnit: _distanceUnit,
                                  onGlassChanged: (g) {
                                    setState(() => _glass = g);
                                    _persist();
                                  },
                                  onToggleUnits: () {
                                    setState(() => _distanceUnit = _distanceUnit == 'km' ? 'miles' : 'km');
                                    _persist();
                                  },
                                  onResetLook: () {
                                    setState(() => _glass = const GlassSettings());
                                    _persist();
                                    _snack('Restored default Frosted Glass look.');
                                  },
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
                // Floating Frosted Glass Android Bottom Navigation Dock
                Align(
                  alignment: Alignment.bottomCenter,
                  child: GlassBottomNav(
                    palette: p,
                    glass: _glass,
                    currentIndex: _tab,
                    historyCount: _rides.length,
                    onTap: (i) => setState(() => _tab = i),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
