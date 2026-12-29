import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/fuel_data.dart';
import '../services/native_bridge.dart';
import '../widgets/glass_widgets.dart';

class CalculatorScreen extends StatefulWidget {
  final AppPalette palette;
  final GlassSettings glass;
  final List<VehiclePreset> garage;
  final VehiclePreset selectedVehicle;
  final String city;
  final String stateName;
  final String currency;
  final String fuelType;
  final String distanceUnit;
  final bool roundTrip;
  final double distanceKm;
  final double efficiencyKmL;
  final double fuelPrice;
  final String priceSource;
  final double extraCost;
  final int passengers;
  final String splitMode;
  final Map<String, double> overridesForCity;
  final ValueChanged<VehiclePreset> onSelectVehicle;
  final void Function(String name, String type, double mileageKmL) onAddVehicle;
  final ValueChanged<VehiclePreset> onRemoveVehicle;
  final ValueChanged<bool> onToggleRoundTrip;
  final ValueChanged<double> onDistanceKmChanged;
  final ValueChanged<double> onEfficiencyKmLChanged;
  final ValueChanged<String> onFuelTypeChanged;
  final ValueChanged<double> onFuelPriceChanged;
  final ValueChanged<double> onExtraCostChanged;
  final ValueChanged<int> onPassengersChanged;
  final ValueChanged<String> onSplitModeChanged;
  final VoidCallback onToggleUnits;
  final VoidCallback onReset;
  final VoidCallback onSaveCustomRate;
  final ValueChanged<Map<String, double>?> onSaveAllOverrides;
  final VoidCallback onSaveRide;

  const CalculatorScreen({
    super.key,
    required this.palette,
    required this.glass,
    required this.garage,
    required this.selectedVehicle,
    required this.city,
    required this.stateName,
    required this.currency,
    required this.fuelType,
    required this.distanceUnit,
    required this.roundTrip,
    required this.distanceKm,
    required this.efficiencyKmL,
    required this.fuelPrice,
    required this.priceSource,
    required this.extraCost,
    required this.passengers,
    required this.splitMode,
    required this.overridesForCity,
    required this.onSelectVehicle,
    required this.onAddVehicle,
    required this.onRemoveVehicle,
    required this.onToggleRoundTrip,
    required this.onDistanceKmChanged,
    required this.onEfficiencyKmLChanged,
    required this.onFuelTypeChanged,
    required this.onFuelPriceChanged,
    required this.onExtraCostChanged,
    required this.onPassengersChanged,
    required this.onSplitModeChanged,
    required this.onToggleUnits,
    required this.onReset,
    required this.onSaveCustomRate,
    required this.onSaveAllOverrides,
    required this.onSaveRide,
  });

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  late TextEditingController _distCtrl;
  late TextEditingController _milCtrl;
  late TextEditingController _priceCtrl;
  late TextEditingController _extraCtrl;

  UnitSpec get _u => unitSpecFor(
        distanceUnit: widget.distanceUnit,
        fuelType: widget.fuelType,
        currency: widget.currency,
      );

  @override
  void initState() {
    super.initState();
    _distCtrl = TextEditingController(text: formatCleanNumber(widget.distanceKm * _u.distanceFactor));
    _milCtrl = TextEditingController(text: formatCleanNumber(widget.efficiencyKmL * _u.mileageFactor));
    _priceCtrl = TextEditingController(text: widget.fuelPrice > 0 ? widget.fuelPrice.toStringAsFixed(2) : '');
    _extraCtrl = TextEditingController(text: widget.extraCost > 0 ? formatCleanNumber(widget.extraCost) : '');
  }

  @override
  void didUpdateWidget(covariant CalculatorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final unitChanged = oldWidget.distanceUnit != widget.distanceUnit ||
        oldWidget.fuelType != widget.fuelType ||
        oldWidget.currency != widget.currency;
    if (unitChanged || (oldWidget.distanceKm - widget.distanceKm).abs() > 0.001) {
      final expected = formatCleanNumber(widget.distanceKm * _u.distanceFactor);
      if ((safeDouble(_distCtrl.text) - widget.distanceKm * _u.distanceFactor).abs() > 0.02 || unitChanged) {
        _setCtrl(_distCtrl, widget.distanceKm > 0 ? expected : '');
      }
    }
    if (unitChanged || (oldWidget.efficiencyKmL - widget.efficiencyKmL).abs() > 0.001) {
      final expected = formatCleanNumber(widget.efficiencyKmL * _u.mileageFactor);
      if ((safeDouble(_milCtrl.text) - widget.efficiencyKmL * _u.mileageFactor).abs() > 0.02 || unitChanged) {
        _setCtrl(_milCtrl, widget.efficiencyKmL > 0 ? expected : '');
      }
    }
    if ((oldWidget.fuelPrice - widget.fuelPrice).abs() > 0.001) {
      if ((safeDouble(_priceCtrl.text) - widget.fuelPrice).abs() > 0.005) {
        _setCtrl(_priceCtrl, widget.fuelPrice > 0 ? widget.fuelPrice.toStringAsFixed(2) : '');
      }
    }
    if (oldWidget.extraCost != widget.extraCost && widget.extraCost == 0 && _extraCtrl.text.isNotEmpty) {
      _setCtrl(_extraCtrl, '');
    }
  }

  void _setCtrl(TextEditingController c, String v) {
    c.value = TextEditingValue(text: v, selection: TextSelection.collapsed(offset: v.length));
  }

  @override
  void dispose() {
    _distCtrl.dispose();
    _milCtrl.dispose();
    _priceCtrl.dispose();
    _extraCtrl.dispose();
    super.dispose();
  }

  RideCalculation? get _calc => calculateRideTotals(
        distance: widget.distanceKm * _u.distanceFactor * (widget.roundTrip ? 2 : 1),
        mileage: widget.efficiencyKmL * _u.mileageFactor,
        price: widget.fuelPrice,
        additionalCost: widget.extraCost,
        passengers: widget.passengers,
        splitMode: widget.splitMode,
        distanceUnit: widget.distanceUnit,
        fuelType: widget.fuelType,
        currency: widget.currency,
      );

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final u = _u;
    final calc = _calc;
    final total = calc?.totalCost ?? 0;
    final totalDist = widget.distanceKm * u.distanceFactor * (widget.roundTrip ? 2 : 1);
    final fuelPct = calc?.fuelPercent ?? 0;
    final extraPct = total > 0 ? 100 - fuelPct : 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        // Trip Hero Card with real frosted BackdropFilter overlay
        Container(
          height: 222,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: p.glassBorder, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: p.dark ? Colors.black.withValues(alpha: 0.4) : const Color(0xFF102A36).withValues(alpha: 0.14),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(27),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColorFiltered(
                  colorFilter: p.dark
                      ? ColorFilter.mode(Colors.black.withValues(alpha: 0.34), BlendMode.darken)
                      : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                  child: Image.asset(
                    widget.selectedVehicle.sceneAsset,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, 0.25),
                  ),
                ),
                Positioned(
                  top: 14,
                  left: 14,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(16, 11, 18, 12),
                        decoration: BoxDecoration(
                          color: p.dark
                              ? const Color(0xFF0A1B24).withValues(alpha: 0.66)
                              : Colors.white.withValues(alpha: 0.60),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: p.dark ? Colors.white.withValues(alpha: 0.18) : Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Estimated total',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: p.dark ? const Color(0xFFB7D2D9) : const Color(0xFF284654),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatMoney(total, widget.currency),
                              style: TextStyle(
                                fontSize: 33,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.1,
                                color: p.dark ? Colors.white : const Color(0xFF0E2430),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                              decoration: BoxDecoration(
                                color: p.dark
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : const Color(0xFF102834).withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                calc != null
                                    ? '${formatMoney(calc.costPerDistance, widget.currency)} per ${u.distance}'
                                    : 'Enter trip details',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: p.dark ? const Color(0xFFD6EDF2) : const Color(0xFF163544),
                                ),
                              ),
                            ),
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

        // One way / Round trip segmented glass toggle
        GlassCard(
          palette: p,
          glass: widget.glass,
          radius: 999,
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              _SegmentTab(
                palette: p,
                label: 'One way',
                icon: Icons.arrow_forward_rounded,
                active: !widget.roundTrip,
                onTap: () {
                  triggerHaptic(widget.glass.haptics);
                  widget.onToggleRoundTrip(false);
                },
              ),
              _SegmentTab(
                palette: p,
                label: 'Round trip',
                icon: Icons.swap_horiz_rounded,
                active: widget.roundTrip,
                onTap: () {
                  triggerHaptic(widget.glass.haptics);
                  widget.onToggleRoundTrip(true);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Vehicle Garage Card
        GlassCard(
          palette: p,
          glass: widget.glass,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Your vehicle',
                      style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800, color: p.ink),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _openAddVehicleSheet,
                    icon: Icon(Icons.add_rounded, size: 18, color: p.accentText),
                    label: Text(
                      'Add vehicle',
                      style: TextStyle(fontWeight: FontWeight.w700, color: p.accentText, fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.96,
                ),
                itemCount: widget.garage.length,
                itemBuilder: (ctx, i) {
                  final v = widget.garage[i];
                  final selected = v.id == widget.selectedVehicle.id;
                  final spec = unitSpecFor(
                    distanceUnit: widget.distanceUnit,
                    fuelType: v.defaultFuel,
                    currency: widget.currency,
                  );
                  return Stack(
                    children: [
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            triggerHaptic(widget.glass.haptics);
                            widget.onSelectVehicle(v);
                          },
                          child: Ink(
                            width: double.infinity,
                            height: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              color: selected ? p.accentSoft : p.fieldBg,
                              border: Border.all(
                                color: selected ? p.accent : p.glassBorder,
                                width: selected ? 1.8 : 1.0,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  v.kind == 'scooter'
                                      ? Icons.two_wheeler_rounded
                                      : v.kind == 'suv'
                                          ? Icons.directions_car_filled_rounded
                                          : Icons.directions_car_rounded,
                                  size: 30,
                                  color: selected ? p.accent : p.teal,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  v.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: p.ink),
                                ),
                                Text(
                                  '${formatCleanNumber(v.mileageKmL * spec.mileageFactor)} ${spec.mileage}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: p.muted),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (selected)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
                            child: const Icon(Icons.check_rounded, size: 12, color: Colors.white),
                          ),
                        ),
                      if (!v.isDefault && widget.garage.length > 1)
                        Positioned(
                          top: 4,
                          left: 4,
                          child: GestureDetector(
                            onTap: () {
                              triggerHaptic(widget.glass.haptics);
                              widget.onRemoveVehicle(v);
                            },
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: p.cardBase.withValues(alpha: 0.9),
                                shape: BoxShape.circle,
                                border: Border.all(color: p.glassBorder),
                              ),
                              child: Icon(Icons.close_rounded, size: 13, color: p.danger),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Trip Details Card
        GlassCard(
          palette: p,
          glass: widget.glass,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Trip details',
                      style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800, color: p.ink),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      triggerHaptic(widget.glass.haptics);
                      widget.onReset();
                    },
                    icon: Icon(Icons.refresh_rounded, size: 17, color: p.muted),
                    label: Text('Reset', style: TextStyle(fontWeight: FontWeight.w700, color: p.muted, fontSize: 13)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _NumberField(
                      palette: p,
                      label: widget.roundTrip ? 'One-way dist.' : 'Distance',
                      controller: _distCtrl,
                      hint: '0',
                      suffixWidget: _UnitChip(
                        palette: p,
                        label: u.distance,
                        onTap: widget.onToggleUnits,
                      ),
                      onChanged: (v) {
                        final val = safeDouble(v);
                        widget.onDistanceKmChanged(val / u.distanceFactor);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _NumberField(
                      palette: p,
                      label: 'Mileage',
                      controller: _milCtrl,
                      hint: '0',
                      suffixWidget: _UnitChip(
                        palette: p,
                        label: u.mileage,
                        onTap: widget.onToggleUnits,
                      ),
                      onChanged: (v) {
                        final val = safeDouble(v);
                        widget.onEfficiencyKmLChanged(val / u.mileageFactor);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [5, 15, 30, 50].map((add) {
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: add == 50 ? 0 : 6),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            triggerHaptic(widget.glass.haptics);
                            final nextKm = widget.distanceKm + (add / u.distanceFactor);
                            widget.onDistanceKmChanged(nextKm);
                          },
                          child: Ink(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: p.fieldBg,
                              border: Border.all(color: p.glassBorder),
                            ),
                            child: Center(
                              child: Text(
                                '+$add',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.muted),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Fuel type', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink)),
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
                              value: widget.fuelType,
                              isExpanded: true,
                              dropdownColor: p.cardBase,
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.ink),
                              items: fuelNames.entries
                                  .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  triggerHaptic(widget.glass.haptics);
                                  widget.onFuelTypeChanged(v);
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _NumberField(
                      palette: p,
                      label: 'Fuel price',
                      labelTrailing: GestureDetector(
                        onTap: _openAboutPriceSheet,
                        child: Icon(Icons.info_outline_rounded, size: 15, color: p.faded),
                      ),
                      controller: _priceCtrl,
                      hint: 'Rate',
                      prefix: currencySymbols[widget.currency] ?? '₹',
                      suffixText: '/ ${u.rate}',
                      onChanged: (v) => widget.onFuelPriceChanged(safeDouble(v)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _NumberField(
                      palette: p,
                      label: 'Extra costs',
                      controller: _extraCtrl,
                      hint: '0.00',
                      prefix: currencySymbols[widget.currency] ?? '₹',
                      onChanged: (v) => widget.onExtraCostChanged(safeDouble(v)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Riders (incl. you)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink)),
                        const SizedBox(height: 6),
                        Container(
                          height: 48,
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: p.fieldBg,
                            border: Border.all(color: p.glassBorder),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _CircleStepBtn(
                                palette: p,
                                icon: Icons.remove_rounded,
                                enabled: widget.passengers > 1,
                                onTap: () {
                                  triggerHaptic(widget.glass.haptics);
                                  widget.onPassengersChanged(clampInt(widget.passengers - 1, 1, 20));
                                },
                              ),
                              Text(
                                '${widget.passengers}',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.ink),
                              ),
                              _CircleStepBtn(
                                palette: p,
                                icon: Icons.add_rounded,
                                enabled: widget.passengers < 20,
                                onTap: () {
                                  triggerHaptic(widget.glass.haptics);
                                  widget.onPassengersChanged(clampInt(widget.passengers + 1, 1, 20));
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (widget.passengers > 1) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: p.fieldBg,
                    border: Border.all(color: p.glassBorder),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: widget.splitMode,
                      isExpanded: true,
                      dropdownColor: p.cardBase,
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.ink),
                      items: const [
                        DropdownMenuItem(value: 'equal', child: Text('Split equally among all riders')),
                        DropdownMenuItem(value: 'driver_pays', child: Text('Driver pays fuel, others split extras')),
                      ],
                      onChanged: (v) {
                        if (v != null) widget.onSplitModeChanged(v);
                      },
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Divider(color: p.glassBorder, height: 1),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.location_on_rounded, size: 14, color: p.teal),
                      const SizedBox(width: 4),
                      Text(
                        '${widget.priceSource} · ${widget.city}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.teal),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.priceSource == 'Your rate' && widget.fuelPrice > 0)
                        TextButton(
                          onPressed: widget.onSaveCustomRate,
                          child: Text('Save rate', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.accentText)),
                        ),
                      TextButton.icon(
                        onPressed: _openManageRatesSheet,
                        icon: Icon(Icons.tune_rounded, size: 15, color: p.muted),
                        label: Text('Manage rates', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.muted)),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Cost Breakdown Card
        GlassCard(
          palette: p,
          glass: widget.glass,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Cost breakdown',
                      style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800, color: p.ink),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(color: p.tealSoft, borderRadius: BorderRadius.circular(999)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.route_rounded, size: 14, color: p.teal),
                        const SizedBox(width: 4),
                        Text(
                          '${formatCleanNumber(totalDist > 0 ? totalDist : 0)} ${u.distance}',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.teal),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _BreakdownRow(palette: p, icon: Icons.water_drop_rounded, label: 'Fuel needed', value: calc != null ? '${formatAmount(calc.fuelNeeded)} ${u.rate}' : '—'),
              const SizedBox(height: 10),
              _BreakdownRow(palette: p, icon: Icons.local_gas_station_rounded, label: 'Fuel cost', value: calc != null ? formatMoney(calc.fuelCost, widget.currency) : '—'),
              const SizedBox(height: 10),
              _BreakdownRow(palette: p, icon: Icons.confirmation_number_rounded, label: 'Extra costs', value: formatMoney(widget.extraCost, widget.currency)),
              if (widget.passengers > 1 && calc != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                  decoration: BoxDecoration(
                    color: p.tealSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.group_rounded, size: 18, color: p.teal),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          calc.driverPays
                              ? 'Per passenger · driver pays ${formatMoney(calc.fuelCost, widget.currency)}'
                              : 'Per rider · ${widget.passengers} riders',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.teal),
                        ),
                      ),
                      Text(
                        formatMoney(calc.perPersonCost, widget.currency),
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: p.teal),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 8,
                  child: Row(
                    children: [
                      if (fuelPct > 0) Expanded(flex: fuelPct, child: Container(color: const Color(0xFF1D9D8F))),
                      if (extraPct > 0) Expanded(flex: extraPct, child: Container(color: const Color(0xFFFF9A56))),
                      if (fuelPct == 0 && extraPct == 0) Expanded(child: Container(color: p.muted.withValues(alpha: 0.16))),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Fuel $fuelPct%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.muted)),
                  Text('Extras $extraPct%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.muted)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: GlassPillButton(
                      palette: p,
                      label: 'Save ride',
                      icon: Icons.bookmark_rounded,
                      primary: true,
                      onPressed: calc != null
                          ? () {
                              triggerHaptic(widget.glass.haptics, true);
                              widget.onSaveRide();
                            }
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: GlassPillButton(
                      palette: p,
                      label: 'Share',
                      icon: Icons.share_rounded,
                      onPressed: calc != null ? () => _openShareSheet(calc, totalDist) : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openAddVehicleSheet() {
    final nameCtrl = TextEditingController();
    final milCtrl = TextEditingController();
    String type = 'Bike / Scooter';
    showGlassSheet(
      context: context,
      palette: widget.palette,
      glass: widget.glass,
      title: 'Add a vehicle',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) {
          final p = widget.palette;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SheetTextField(palette: p, label: 'Vehicle name', controller: nameCtrl, hint: 'e.g. Royal Enfield'),
              const SizedBox(height: 12),
              Text('Type', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink)),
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
                    value: type,
                    isExpanded: true,
                    dropdownColor: p.cardBase,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: p.ink),
                    items: const [
                      DropdownMenuItem(value: 'Bike / Scooter', child: Text('Bike / Scooter')),
                      DropdownMenuItem(value: 'Car / Sedan', child: Text('Car / Sedan')),
                      DropdownMenuItem(value: 'SUV / Heavy', child: Text('SUV / Heavy')),
                      DropdownMenuItem(value: 'EV Vehicle', child: Text('Electric car')),
                      DropdownMenuItem(value: 'CNG Car', child: Text('CNG car')),
                    ],
                    onChanged: (v) {
                      if (v != null) setSheetState(() => type = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _SheetTextField(
                palette: p,
                label: 'Efficiency (${type == 'EV Vehicle' ? 'km/kWh' : type == 'CNG Car' ? 'km/kg' : 'km/L'})',
                controller: milCtrl,
                hint: 'e.g. 40',
                numeric: true,
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(child: GlassPillButton(palette: p, label: 'Cancel', onPressed: () => Navigator.of(ctx).pop())),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassPillButton(
                      palette: p,
                      label: 'Save vehicle',
                      primary: true,
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        final mil = safeDouble(milCtrl.text);
                        if (name.isEmpty || mil <= 0) return;
                        triggerHaptic(widget.glass.haptics, true);
                        widget.onAddVehicle(name, type, mil);
                        Navigator.of(ctx).pop();
                      },
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  void _openManageRatesSheet() {
    final ctrls = {
      for (final f in fuelNames.keys)
        f: TextEditingController(
          text: widget.overridesForCity[f]?.toStringAsFixed(2) ?? '',
        ),
    };
    showGlassSheet(
      context: context,
      palette: widget.palette,
      glass: widget.glass,
      title: 'Saved fuel rates',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${widget.city} · ${widget.currency}. Leave a field blank to use the regional estimate.',
            style: TextStyle(fontSize: 13, color: widget.palette.muted),
          ),
          const SizedBox(height: 12),
          ...fuelNames.entries.map((e) {
            final unit = unitSpecFor(distanceUnit: widget.distanceUnit, fuelType: e.key, currency: widget.currency).rate;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _SheetTextField(
                palette: widget.palette,
                label: '${e.value} (${currencySymbols[widget.currency]}/$unit)',
                controller: ctrls[e.key]!,
                hint: 'Estimate',
                numeric: true,
              ),
            );
          }),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: GlassPillButton(
                  palette: widget.palette,
                  label: 'Clear overrides',
                  onPressed: () {
                    widget.onSaveAllOverrides(null);
                    Navigator.of(context).pop();
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GlassPillButton(
                  palette: widget.palette,
                  label: 'Save rates',
                  primary: true,
                  onPressed: () {
                    final map = <String, double>{};
                    for (final entry in ctrls.entries) {
                      final val = safeDouble(entry.value.text);
                      if (val > 0) map[entry.key] = val;
                    }
                    widget.onSaveAllOverrides(map.isEmpty ? null : map);
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openAboutPriceSheet() {
    final p = widget.palette;
    showGlassSheet(
      context: context,
      palette: p,
      glass: widget.glass,
      title: 'About this price',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _InfoRow(palette: p, label: 'Source', value: widget.priceSource),
          _InfoRow(palette: p, label: 'Location', value: widget.city),
          _InfoRow(palette: p, label: 'Fuel', value: fuelNames[widget.fuelType] ?? widget.fuelType),
          _InfoRow(palette: p, label: 'Rate', value: '${formatMoney(widget.fuelPrice, widget.currency)}/${_u.rate}'),
          const SizedBox(height: 12),
          Text(
            'Reference prices are planning estimates from the built-in September 2026 table, not live pump quotes. Confirm at your station or save your own rate on this device.',
            style: TextStyle(fontSize: 13, color: p.muted, height: 1.5),
          ),
          const SizedBox(height: 16),
          GlassPillButton(palette: p, label: 'Got it', primary: true, onPressed: () => Navigator.of(context).pop()),
        ],
      ),
    );
  }

  void _openShareSheet(RideCalculation calc, double totalDist) {
    final p = widget.palette;
    final u = _u;
    final lines = [
      'FuelFlow · Ride receipt · ${formatShortDate(DateTime.now().millisecondsSinceEpoch)}',
      'Vehicle: ${widget.selectedVehicle.name}',
      'Location: ${widget.city}',
      '${widget.roundTrip ? 'Round trip' : 'One way'}: ${formatCleanNumber(totalDist)} ${u.distance}',
      'Efficiency: ${formatCleanNumber(widget.efficiencyKmL * u.mileageFactor)} ${u.mileage}',
      '${fuelNames[widget.fuelType]}: ${formatMoney(widget.fuelPrice, widget.currency)}/${u.rate}',
      'Fuel needed: ${formatAmount(calc.fuelNeeded)} ${u.rate}',
      'Fuel cost: ${formatMoney(calc.fuelCost, widget.currency)}',
      'Extra costs: ${formatMoney(widget.extraCost, widget.currency)}',
      'Ride total: ${formatMoney(calc.totalCost, widget.currency)}',
      if (widget.passengers > 1)
        '${calc.driverPays ? 'Per passenger (driver pays fuel)' : 'Per rider (${widget.passengers} riders)'}: ${formatMoney(calc.perPersonCost, widget.currency)}',
    ];
    final receiptText = lines.join('\n');

    showGlassSheet(
      context: context,
      palette: p,
      glass: widget.glass,
      title: 'Share receipt',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.fieldBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.glassBorder),
            ),
            child: Column(
              children: [
                _InfoRow(palette: p, label: 'Vehicle', value: widget.selectedVehicle.name),
                _InfoRow(palette: p, label: 'Location', value: widget.city),
                _InfoRow(palette: p, label: widget.roundTrip ? 'Round trip' : 'One way', value: '${formatCleanNumber(totalDist)} ${u.distance}'),
                _InfoRow(palette: p, label: 'Fuel needed', value: '${formatAmount(calc.fuelNeeded)} ${u.rate}'),
                _InfoRow(palette: p, label: 'Fuel cost', value: formatMoney(calc.fuelCost, widget.currency)),
                _InfoRow(palette: p, label: 'Extra costs', value: formatMoney(widget.extraCost, widget.currency)),
                Divider(color: p.glassBorder, height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Ride total', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.ink)),
                    Text(formatMoney(calc.totalCost, widget.currency), style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: p.ink)),
                  ],
                ),
                if (widget.passengers > 1) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Per rider (${widget.passengers})', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.teal)),
                      Text(formatMoney(calc.perPersonCost, widget.currency), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: p.teal)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GlassPillButton(
                  palette: p,
                  label: 'Copy',
                  icon: Icons.copy_rounded,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: receiptText));
                    triggerHaptic(widget.glass.haptics);
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Receipt copied.')));
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GlassPillButton(
                  palette: p,
                  label: 'Share',
                  icon: Icons.share_rounded,
                  primary: true,
                  onPressed: () {
                    triggerHaptic(widget.glass.haptics);
                    NativeBridge.shareText('FuelFlow Ride Receipt', receiptText);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GlassPillButton(
                  palette: p,
                  label: 'WhatsApp',
                  icon: Icons.chat_rounded,
                  onPressed: () {
                    triggerHaptic(widget.glass.haptics);
                    NativeBridge.openUrl('https://wa.me/?text=${Uri.encodeComponent(receiptText)}');
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.palette,
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: active ? palette.cardBase.withValues(alpha: palette.dark ? 0.85 : 0.94) : Colors.transparent,
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: palette.dark ? 0.25 : 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: active ? palette.accentText : palette.muted),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    color: active ? palette.ink : palette.muted,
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

class _NumberField extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final Widget? labelTrailing;
  final TextEditingController controller;
  final String hint;
  final String? prefix;
  final String? suffixText;
  final Widget? suffixWidget;
  final ValueChanged<String> onChanged;

  const _NumberField({
    required this.palette,
    required this.label,
    this.labelTrailing,
    required this.controller,
    required this.hint,
    this.prefix,
    this.suffixText,
    this.suffixWidget,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.ink),
              ),
            ),
            if (labelTrailing != null) ...[const SizedBox(width: 4), labelTrailing!],
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: palette.fieldBg,
            border: Border.all(color: palette.glassBorder),
          ),
          child: Row(
            children: [
              if (prefix != null) ...[
                Text(prefix!, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: palette.faded)),
                const SizedBox(width: 5),
              ],
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: palette.ink),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    hintText: hint,
                    hintStyle: TextStyle(color: palette.faded, fontWeight: FontWeight.w500),
                  ),
                  onChanged: onChanged,
                ),
              ),
              ?suffixWidget,
              if (suffixText != null)
                Text(suffixText!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.muted)),
            ],
          ),
        ),
      ],
    );
  }
}

class _UnitChip extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final VoidCallback onTap;

  const _UnitChip({required this.palette, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: palette.muted.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: palette.muted)),
            const SizedBox(width: 2),
            Icon(Icons.swap_horiz_rounded, size: 12, color: palette.muted),
          ],
        ),
      ),
    );
  }
}

class _CircleStepBtn extends StatelessWidget {
  final AppPalette palette;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _CircleStepBtn({
    required this.palette,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: palette.cardBase.withValues(alpha: enabled ? (palette.dark ? 0.45 : 0.85) : 0.25),
          border: Border.all(color: palette.glassBorder),
        ),
        child: Icon(icon, size: 18, color: enabled ? palette.ink : palette.faded),
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final AppPalette palette;
  final IconData icon;
  final String label;
  final String value;

  const _BreakdownRow({required this.palette, required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: palette.faded),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: palette.muted))),
        Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: palette.ink)),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final String value;

  const _InfoRow({required this.palette, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13.5, color: palette.muted)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: palette.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetTextField extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final TextEditingController controller;
  final String hint;
  final bool numeric;

  const _SheetTextField({
    required this.palette,
    required this.label,
    required this.controller,
    required this.hint,
    this.numeric = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.ink)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: palette.fieldBg,
            border: Border.all(color: palette.glassBorder),
          ),
          child: TextField(
            controller: controller,
            keyboardType: numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: palette.ink),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: hint,
              hintStyle: TextStyle(color: palette.faded, fontWeight: FontWeight.w500),
            ),
          ),
        ),
      ],
    );
  }
}
