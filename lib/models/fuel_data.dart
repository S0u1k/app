import 'dart:convert';
import 'dart:math' as math;

const double kmPerMile = 1.609344;
const double litresPerGallon = 3.785411784;

const Map<String, String> fuelNames = {
  'petrol': 'Regular petrol',
  'speed': 'Premium petrol',
  'diesel': 'Diesel',
  'cng': 'CNG',
  'ev': 'EV charging',
};

const Map<String, String> currencySymbols = {
  'INR': '₹',
  'USD': r'$',
  'EUR': '€',
  'GBP': '£',
  'AED': 'AED',
};

class RegionRate {
  final String key;
  final String name;
  final String state;
  final String currency;
  final Map<String, double> prices;

  const RegionRate({
    required this.key,
    required this.name,
    required this.state,
    required this.currency,
    required this.prices,
  });

  double? priceFor(String fuel) => prices[fuel];
}

const List<RegionRate> kRegions = [
  RegionRate(key: 'KOLKATA', name: 'Kolkata', state: 'West Bengal', currency: 'INR', prices: {'petrol': 113.51, 'speed': 122.01, 'diesel': 99.82, 'cng': 79.00, 'ev': 6.90}),
  RegionRate(key: 'HOWRAH', name: 'Howrah', state: 'West Bengal', currency: 'INR', prices: {'petrol': 113.51, 'speed': 122.01, 'diesel': 99.82, 'cng': 79.00, 'ev': 6.90}),
  RegionRate(key: 'SILIGURI', name: 'Siliguri', state: 'West Bengal', currency: 'INR', prices: {'petrol': 114.10, 'speed': 122.60, 'diesel': 100.40, 'cng': 80.00, 'ev': 6.90}),
  RegionRate(key: 'DURGAPUR', name: 'Durgapur', state: 'West Bengal', currency: 'INR', prices: {'petrol': 113.80, 'speed': 122.30, 'diesel': 100.10, 'cng': 79.50, 'ev': 6.90}),
  RegionRate(key: 'ASANSOL', name: 'Asansol', state: 'West Bengal', currency: 'INR', prices: {'petrol': 113.80, 'speed': 122.30, 'diesel': 100.10, 'cng': 79.50, 'ev': 6.90}),
  RegionRate(key: 'BHUBANESWAR', name: 'Bhubaneswar', state: 'Odisha', currency: 'INR', prices: {'petrol': 109.20, 'speed': 117.70, 'diesel': 99.40, 'cng': 81.00, 'ev': 6.90}),
  RegionRate(key: 'PATNA', name: 'Patna', state: 'Bihar', currency: 'INR', prices: {'petrol': 114.20, 'speed': 122.70, 'diesel': 100.80, 'cng': 84.00, 'ev': 7.20}),
  RegionRate(key: 'RANCHI', name: 'Ranchi', state: 'Jharkhand', currency: 'INR', prices: {'petrol': 106.80, 'speed': 115.30, 'diesel': 98.50, 'cng': 82.00, 'ev': 6.80}),
  RegionRate(key: 'GUWAHATI', name: 'Guwahati', state: 'Assam', currency: 'INR', prices: {'petrol': 105.60, 'speed': 114.10, 'diesel': 98.20, 'cng': 82.00, 'ev': 6.80}),
  RegionRate(key: 'DELHI', name: 'Delhi NCR', state: 'Delhi', currency: 'INR', prices: {'petrol': 102.12, 'speed': 110.62, 'diesel': 95.20, 'cng': 76.59, 'ev': 6.50}),
  RegionRate(key: 'NOIDA', name: 'Noida', state: 'Uttar Pradesh', currency: 'INR', prices: {'petrol': 102.80, 'speed': 111.30, 'diesel': 95.90, 'cng': 78.00, 'ev': 6.60}),
  RegionRate(key: 'GURGAON', name: 'Gurgaon', state: 'Haryana', currency: 'INR', prices: {'petrol': 102.95, 'speed': 111.45, 'diesel': 95.80, 'cng': 79.20, 'ev': 6.50}),
  RegionRate(key: 'CHANDIGARH', name: 'Chandigarh', state: 'Chandigarh', currency: 'INR', prices: {'petrol': 101.40, 'speed': 109.90, 'diesel': 94.30, 'cng': 76.00, 'ev': 6.50}),
  RegionRate(key: 'JAIPUR', name: 'Jaipur', state: 'Rajasthan', currency: 'INR', prices: {'petrol': 114.80, 'speed': 123.30, 'diesel': 100.10, 'cng': 80.50, 'ev': 7.00}),
  RegionRate(key: 'LUCKNOW', name: 'Lucknow', state: 'Uttar Pradesh', currency: 'INR', prices: {'petrol': 103.40, 'speed': 111.90, 'diesel': 96.50, 'cng': 77.50, 'ev': 6.60}),
  RegionRate(key: 'KANPUR', name: 'Kanpur', state: 'Uttar Pradesh', currency: 'INR', prices: {'petrol': 103.20, 'speed': 111.70, 'diesel': 96.30, 'cng': 77.50, 'ev': 6.60}),
  RegionRate(key: 'MUMBAI', name: 'Mumbai', state: 'Maharashtra', currency: 'INR', prices: {'petrol': 111.21, 'speed': 119.71, 'diesel': 97.83, 'cng': 75.00, 'ev': 7.20}),
  RegionRate(key: 'PUNE', name: 'Pune', state: 'Maharashtra', currency: 'INR', prices: {'petrol': 110.88, 'speed': 119.38, 'diesel': 97.40, 'cng': 77.00, 'ev': 6.70}),
  RegionRate(key: 'THANE', name: 'Thane', state: 'Maharashtra', currency: 'INR', prices: {'petrol': 111.30, 'speed': 119.80, 'diesel': 97.90, 'cng': 75.00, 'ev': 7.20}),
  RegionRate(key: 'NAGPUR', name: 'Nagpur', state: 'Maharashtra', currency: 'INR', prices: {'petrol': 111.50, 'speed': 120.00, 'diesel': 98.10, 'cng': 76.00, 'ev': 6.80}),
  RegionRate(key: 'AHMEDABAD', name: 'Ahmedabad', state: 'Gujarat', currency: 'INR', prices: {'petrol': 102.50, 'speed': 111.00, 'diesel': 98.20, 'cng': 78.20, 'ev': 6.80}),
  RegionRate(key: 'SURAT', name: 'Surat', state: 'Gujarat', currency: 'INR', prices: {'petrol': 102.40, 'speed': 110.90, 'diesel': 98.10, 'cng': 78.20, 'ev': 6.80}),
  RegionRate(key: 'BANGALORE', name: 'Bengaluru', state: 'Karnataka', currency: 'INR', prices: {'petrol': 111.68, 'speed': 120.18, 'diesel': 99.56, 'cng': 82.50, 'ev': 6.80}),
  RegionRate(key: 'CHENNAI', name: 'Chennai', state: 'Tamil Nadu', currency: 'INR', prices: {'petrol': 107.77, 'speed': 116.27, 'diesel': 99.55, 'cng': 84.00, 'ev': 7.00}),
  RegionRate(key: 'HYDERABAD', name: 'Hyderabad', state: 'Telangana', currency: 'INR', prices: {'petrol': 116.15, 'speed': 124.65, 'diesel': 104.23, 'cng': 89.00, 'ev': 7.10}),
  RegionRate(key: 'KOCHI', name: 'Kochi', state: 'Kerala', currency: 'INR', prices: {'petrol': 111.90, 'speed': 120.40, 'diesel': 100.40, 'cng': 83.00, 'ev': 7.00}),
  RegionRate(key: 'USA_AVG', name: 'USA National Avg', state: 'USA', currency: 'USD', prices: {'petrol': 3.45, 'speed': 4.10, 'diesel': 3.85, 'cng': 2.90, 'ev': 0.16}),
  RegionRate(key: 'USA_CA', name: 'California', state: 'California', currency: 'USD', prices: {'petrol': 4.75, 'speed': 5.40, 'diesel': 5.10, 'cng': 3.20, 'ev': 0.28}),
  RegionRate(key: 'USA_NY', name: 'New York', state: 'New York', currency: 'USD', prices: {'petrol': 3.60, 'speed': 4.25, 'diesel': 4.05, 'cng': 3.00, 'ev': 0.20}),
  RegionRate(key: 'UK_AVG', name: 'London / UK', state: 'UK', currency: 'GBP', prices: {'petrol': 1.48, 'speed': 1.62, 'diesel': 1.55, 'cng': 1.30, 'ev': 0.32}),
  RegionRate(key: 'EU_GERMANY', name: 'Germany', state: 'Germany', currency: 'EUR', prices: {'petrol': 1.76, 'speed': 1.94, 'diesel': 1.68, 'cng': 1.45, 'ev': 0.38}),
  RegionRate(key: 'EU_FRANCE', name: 'France', state: 'France', currency: 'EUR', prices: {'petrol': 1.81, 'speed': 1.99, 'diesel': 1.74, 'cng': 1.50, 'ev': 0.25}),
  RegionRate(key: 'UAE_DUBAI', name: 'Dubai', state: 'UAE', currency: 'AED', prices: {'petrol': 3.03, 'speed': 3.25, 'diesel': 3.10, 'cng': 2.50, 'ev': 0.30}),
];

RegionRate? findRegionByQuery(String query) {
  final clean = query.trim().toUpperCase();
  if (clean.isEmpty) return null;
  if (RegExp(r'^\d{6}$').hasMatch(clean)) {
    const pinMap = {
      '70': 'KOLKATA',
      '71': 'KOLKATA',
      '72': 'KOLKATA',
      '73': 'KOLKATA',
      '74': 'KOLKATA',
      '11': 'DELHI',
      '40': 'MUMBAI',
      '56': 'BANGALORE',
      '60': 'CHENNAI',
      '50': 'HYDERABAD',
      '38': 'AHMEDABAD',
    };
    final mapped = pinMap[clean.substring(0, 2)];
    if (mapped != null) return kRegions.firstWhere((r) => r.key == mapped);
  }
  const aliases = {
    'NEW DELHI': 'DELHI',
    'DELHI NCR': 'DELHI',
    'BENGALURU': 'BANGALORE',
    'GURUGRAM': 'GURGAON',
    'LONDON': 'UK_AVG',
  };
  final target = aliases[clean] ?? clean;
  for (final r in kRegions) {
    if (r.key == target || r.name.toUpperCase() == target) return r;
  }
  for (final r in kRegions) {
    if (r.name.toUpperCase().contains(target) || target.contains(r.name.toUpperCase())) return r;
  }
  return null;
}

class UnitSpec {
  final String distance;
  final String rate;
  final String consumption;
  final String mileage;
  final double distanceFactor;
  final double mileageFactor;

  const UnitSpec({
    required this.distance,
    required this.rate,
    required this.consumption,
    required this.mileage,
    required this.distanceFactor,
    required this.mileageFactor,
  });
}

UnitSpec unitSpecFor({
  required String distanceUnit,
  required String fuelType,
  required String currency,
}) {
  final miles = distanceUnit == 'miles';
  final special = fuelType == 'ev' ? 'kWh' : (fuelType == 'cng' ? 'kg' : null);
  final distance = miles ? 'mi' : 'km';
  final consumption = special ?? (miles ? 'gal' : 'L');
  final rate = special ?? (currency == 'USD' ? 'gal' : 'L');
  return UnitSpec(
    distance: distance,
    rate: rate,
    consumption: consumption,
    mileage: (miles && special == null) ? 'MPG' : '$distance/$consumption',
    distanceFactor: miles ? 1 / kmPerMile : 1,
    mileageFactor: miles ? (special != null ? 1 : litresPerGallon) / kmPerMile : 1,
  );
}

class RideCalculation {
  final double fuelNeeded;
  final double fuelCost;
  final double totalCost;
  final double perPersonCost;
  final bool driverPays;
  final double costPerDistance;
  final int fuelPercent;

  const RideCalculation({
    required this.fuelNeeded,
    required this.fuelCost,
    required this.totalCost,
    required this.perPersonCost,
    required this.driverPays,
    required this.costPerDistance,
    required this.fuelPercent,
  });
}

RideCalculation? calculateRideTotals({
  required double distance,
  required double mileage,
  required double price,
  double additionalCost = 0,
  int passengers = 1,
  String splitMode = 'equal',
  required String distanceUnit,
  required String fuelType,
  required String currency,
}) {
  if (!distance.isFinite || !mileage.isFinite || !price.isFinite || !additionalCost.isFinite) return null;
  if (distance <= 0 || mileage <= 0 || price <= 0 || additionalCost < 0) return null;
  if (passengers < 1 || passengers > 20) return null;

  final u = unitSpecFor(distanceUnit: distanceUnit, fuelType: fuelType, currency: currency);
  double fuelNeeded = distance / mileage;
  if (u.consumption != u.rate) {
    fuelNeeded *= u.rate == 'L' ? litresPerGallon : 1 / litresPerGallon;
  }
  final fuelCents = (fuelNeeded * price * 100).round();
  final extraCents = (additionalCost * 100).round();
  final totalCents = fuelCents + extraCents;
  final driverPays = passengers > 1 && splitMode == 'driver_pays';
  final share = driverPays ? extraCents / (passengers - 1) : totalCents / passengers;
  return RideCalculation(
    fuelNeeded: fuelNeeded,
    fuelCost: fuelCents / 100,
    totalCost: totalCents / 100,
    perPersonCost: share.round() / 100,
    driverPays: driverPays,
    costPerDistance: totalCents / (100 * distance),
    fuelPercent: totalCents > 0 ? (100 * fuelCents / totalCents).round() : 0,
  );
}

class VehiclePreset {
  final String id;
  final String name;
  final double mileageKmL;
  final String type;
  final bool isDefault;

  const VehiclePreset({
    required this.id,
    required this.name,
    required this.mileageKmL,
    required this.type,
    this.isDefault = false,
  });

  String get kind {
    final lower = type.toLowerCase();
    if (lower.contains('suv') || lower.contains('heavy')) return 'suv';
    if (lower.contains('scooter') || lower.contains('bike')) return 'scooter';
    return 'sedan';
  }

  String get defaultFuel {
    final lower = type.toLowerCase();
    if (lower.contains('ev')) return 'ev';
    if (lower.contains('cng')) return 'cng';
    return 'petrol';
  }

  String get sceneAsset => 'assets/images/coast-$kind.webp';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'mileage': mileageKmL,
        'type': type,
        'isDefault': isDefault,
      };

  factory VehiclePreset.fromJson(Map<String, dynamic> json) => VehiclePreset(
        id: json['id'] as String,
        name: json['name'] as String,
        mileageKmL: (json['mileage'] as num).toDouble(),
        type: json['type'] as String,
        isDefault: json['isDefault'] as bool? ?? false,
      );
}

const List<VehiclePreset> kDefaultVehicles = [
  VehiclePreset(id: 'v1', name: 'Scooter', mileageKmL: 45, type: 'Bike / Scooter', isDefault: true),
  VehiclePreset(id: 'v2', name: 'Sedan', mileageKmL: 16, type: 'Car / Sedan', isDefault: true),
  VehiclePreset(id: 'v3', name: 'SUV', mileageKmL: 12, type: 'SUV / Heavy', isDefault: true),
];

class SavedRide {
  final String id;
  final int createdAt;
  final String vehicleName;
  final String location;
  final String fuelType;
  final bool roundTrip;
  final double distance;
  final String distanceUnit;
  final double mileage;
  final double price;
  final double additionalCost;
  final String currency;
  final int passengers;
  final String splitMode;
  final double totalCost;
  final double fuelCost;
  final double fuelNeeded;
  final double perPersonCost;

  const SavedRide({
    required this.id,
    required this.createdAt,
    required this.vehicleName,
    required this.location,
    required this.fuelType,
    required this.roundTrip,
    required this.distance,
    required this.distanceUnit,
    required this.mileage,
    required this.price,
    required this.additionalCost,
    required this.currency,
    required this.passengers,
    required this.splitMode,
    required this.totalCost,
    required this.fuelCost,
    required this.fuelNeeded,
    required this.perPersonCost,
  });

  double get distanceKm {
    final u = unitSpecFor(distanceUnit: distanceUnit, fuelType: fuelType, currency: currency);
    return distance / u.distanceFactor;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': createdAt,
        'vehicleName': vehicleName,
        'location': location,
        'fuelType': fuelType,
        'roundTrip': roundTrip,
        'distance': distance,
        'distanceUnit': distanceUnit,
        'mileage': mileage,
        'price': price,
        'additionalCost': additionalCost,
        'currency': currency,
        'passengers': passengers,
        'splitMode': splitMode,
        'totalCost': totalCost,
        'fuelCost': fuelCost,
        'fuelNeeded': fuelNeeded,
        'perPersonCost': perPersonCost,
      };

  factory SavedRide.fromJson(Map<String, dynamic> json) => SavedRide(
        id: json['id'] as String,
        createdAt: (json['createdAt'] as num).toInt(),
        vehicleName: json['vehicleName'] as String,
        location: json['location'] as String? ?? 'Kolkata',
        fuelType: json['fuelType'] as String? ?? 'petrol',
        roundTrip: json['roundTrip'] as bool? ?? false,
        distance: (json['distance'] as num).toDouble(),
        distanceUnit: json['distanceUnit'] as String? ?? 'km',
        mileage: (json['mileage'] as num).toDouble(),
        price: (json['price'] as num).toDouble(),
        additionalCost: (json['additionalCost'] as num?)?.toDouble() ?? 0,
        currency: json['currency'] as String? ?? 'INR',
        passengers: (json['passengers'] as num?)?.toInt() ?? 1,
        splitMode: json['splitMode'] as String? ?? 'equal',
        totalCost: (json['totalCost'] as num).toDouble(),
        fuelCost: (json['fuelCost'] as num?)?.toDouble() ?? (json['totalCost'] as num).toDouble(),
        fuelNeeded: (json['fuelNeeded'] as num?)?.toDouble() ?? 0,
        perPersonCost: (json['perPersonCost'] as num?)?.toDouble() ?? (json['totalCost'] as num).toDouble(),
      );
}

class StationQuote {
  final String cityKey;
  final String fuel;
  final String currency;
  final String name;
  final double price;
  final int dateMs;

  const StationQuote({
    required this.cityKey,
    required this.fuel,
    required this.currency,
    required this.name,
    required this.price,
    required this.dateMs,
  });

  Map<String, dynamic> toJson() => {
        'cityKey': cityKey,
        'fuel': fuel,
        'currency': currency,
        'name': name,
        'price': price,
        'dateMs': dateMs,
      };

  factory StationQuote.fromJson(Map<String, dynamic> json) => StationQuote(
        cityKey: json['cityKey'] as String,
        fuel: json['fuel'] as String,
        currency: json['currency'] as String,
        name: json['name'] as String,
        price: (json['price'] as num).toDouble(),
        dateMs: (json['dateMs'] as num).toInt(),
      );
}

class PriceSnapshot {
  final String date;
  final double price;
  final String cityKey;
  final String fuelType;
  final String currency;

  const PriceSnapshot({
    required this.date,
    required this.price,
    required this.cityKey,
    required this.fuelType,
    required this.currency,
  });

  Map<String, dynamic> toJson() => {
        'date': date,
        'price': price,
        'cityKey': cityKey,
        'fuelType': fuelType,
        'currency': currency,
      };

  factory PriceSnapshot.fromJson(Map<String, dynamic> json) => PriceSnapshot(
        date: json['date'] as String,
        price: (json['price'] as num).toDouble(),
        cityKey: json['cityKey'] as String,
        fuelType: json['fuelType'] as String,
        currency: json['currency'] as String,
      );
}

class GlassSettings {
  final String preset;
  final double blur;
  final double opacity;
  final bool darkMode;
  final String accent;
  final bool haptics;

  const GlassSettings({
    this.preset = 'frosted',
    this.blur = 22,
    this.opacity = 0.68,
    this.darkMode = false,
    this.accent = 'coral',
    this.haptics = true,
  });

  GlassSettings copyWith({
    String? preset,
    double? blur,
    double? opacity,
    bool? darkMode,
    String? accent,
    bool? haptics,
  }) =>
      GlassSettings(
        preset: preset ?? this.preset,
        blur: blur ?? this.blur,
        opacity: opacity ?? this.opacity,
        darkMode: darkMode ?? this.darkMode,
        accent: accent ?? this.accent,
        haptics: haptics ?? this.haptics,
      );

  Map<String, dynamic> toJson() => {
        'preset': preset,
        'blur': blur,
        'opacity': opacity,
        'darkMode': darkMode,
        'accent': accent,
        'haptics': haptics,
      };

  factory GlassSettings.fromJson(Map<String, dynamic> json) => GlassSettings(
        preset: json['preset'] as String? ?? 'frosted',
        blur: (json['blur'] as num?)?.toDouble() ?? 22,
        opacity: (json['opacity'] as num?)?.toDouble() ?? 0.68,
        darkMode: json['darkMode'] as bool? ?? false,
        accent: json['accent'] as String? ?? 'coral',
        haptics: json['haptics'] as bool? ?? true,
      );
}

String dayKeyOf([DateTime? dt]) {
  final d = dt ?? DateTime.now();
  return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

String formatAmount(double value) {
  final fixed = value.toStringAsFixed(2);
  final parts = fixed.split('.');
  final intPart = parts[0];
  final isNeg = intPart.startsWith('-');
  final digits = isNeg ? intPart.substring(1) : intPart;
  String formatted = digits;
  if (digits.length > 3) {
    final last3 = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    final buf = StringBuffer();
    for (var i = 0; i < rest.length; i++) {
      final posFromEnd = rest.length - i;
      buf.write(rest[i]);
      if (posFromEnd > 1 && posFromEnd % 2 == 1) buf.write(',');
    }
    formatted = '$buf,$last3';
  }
  return '${isNeg ? '-' : ''}$formatted.${parts[1]}';
}

String formatMoney(double value, String currency) {
  final sym = currencySymbols[currency] ?? '₹';
  return currency == 'AED' ? 'AED ${formatAmount(value)}' : '$sym${formatAmount(value)}';
}

String formatCleanNumber(double value) {
  if (!value.isFinite) return '0';
  final rounded = (value * 100).round() / 100;
  if (rounded == rounded.roundToDouble()) return rounded.toInt().toString();
  final s = rounded.toStringAsFixed(2);
  return s.endsWith('0') ? s.substring(0, s.length - 1) : s;
}

String formatShortDate(int millis) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final d = DateTime.fromMillisecondsSinceEpoch(millis);
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

String formatDateTimeShort(int millis) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final d = DateTime.fromMillisecondsSinceEpoch(millis);
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  return '${d.day} ${months[d.month - 1]} · $hh:$mm';
}

String prettyJson(Map<String, dynamic> map) => const JsonEncoder.withIndent('  ').convert(map);

double safeDouble(String raw, [double fallback = 0]) => double.tryParse(raw.trim()) ?? fallback;

int clampInt(int v, int lo, int hi) => math.max(lo, math.min(hi, v));
