import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/fuel_data.dart';

class AppPalette {
  final bool dark;
  final Color accent;
  final Color accentStrong;
  final Color accentText;
  final Color accentSoft;
  final Color teal;
  final Color tealSoft;
  final Color danger;
  final Color ink;
  final Color muted;
  final Color faded;
  final Color bgTop;
  final Color bgBottom;
  final Color orb1;
  final Color orb2;
  final Color orb3;
  final Color cardBase;
  final Color glassBorder;
  final Color fieldBg;

  const AppPalette({
    required this.dark,
    required this.accent,
    required this.accentStrong,
    required this.accentText,
    required this.accentSoft,
    required this.teal,
    required this.tealSoft,
    required this.danger,
    required this.ink,
    required this.muted,
    required this.faded,
    required this.bgTop,
    required this.bgBottom,
    required this.orb1,
    required this.orb2,
    required this.orb3,
    required this.cardBase,
    required this.glassBorder,
    required this.fieldBg,
  });

  factory AppPalette.from(GlassSettings glass) {
    final dark = glass.darkMode;
    Color accent;
    Color strong;
    Color text;
    switch (glass.accent) {
      case 'teal':
        accent = dark ? const Color(0xFF3ED1BE) : const Color(0xFF0F8D82);
        strong = dark ? const Color(0xFF28B3A2) : const Color(0xFF0B6F67);
        text = dark ? const Color(0xFF79EBDA) : const Color(0xFF0B6A62);
        break;
      case 'emerald':
        accent = dark ? const Color(0xFF4CD495) : const Color(0xFF1B8A5A);
        strong = dark ? const Color(0xFF34B579) : const Color(0xFF146F48);
        text = dark ? const Color(0xFF88E8BC) : const Color(0xFF126541);
        break;
      case 'ocean':
        accent = dark ? const Color(0xFF56B0F5) : const Color(0xFF1B72B8);
        strong = dark ? const Color(0xFF3B97E0) : const Color(0xFF145990);
        text = dark ? const Color(0xFF90D0FA) : const Color(0xFF13558A);
        break;
      default:
        accent = dark ? const Color(0xFFFF7C45) : const Color(0xFFF45A22);
        strong = dark ? const Color(0xFFEC6128) : const Color(0xFFD84610);
        text = dark ? const Color(0xFFFFA580) : const Color(0xFFB53B0C);
    }

    if (dark) {
      return AppPalette(
        dark: true,
        accent: accent,
        accentStrong: strong,
        accentText: text,
        accentSoft: accent.withValues(alpha: 0.17),
        teal: const Color(0xFF6FE3CC),
        tealSoft: const Color(0xFF6FE3CC).withValues(alpha: 0.15),
        danger: const Color(0xFFFF9A8E),
        ink: const Color(0xFFEFF6F7),
        muted: const Color(0xFFAFC4C9),
        faded: const Color(0xFF8BA3A9),
        bgTop: const Color(0xFF071217),
        bgBottom: const Color(0xFF0F2028),
        orb1: const Color(0xFF1DBAA7).withValues(alpha: 0.30),
        orb2: const Color(0xFFFF7D47).withValues(alpha: 0.24),
        orb3: const Color(0xFF3A92D4).withValues(alpha: 0.28),
        cardBase: const Color(0xFF122630),
        glassBorder: Colors.white.withValues(alpha: 0.15),
        fieldBg: const Color(0xFF0D1D24).withValues(alpha: 0.62),
      );
    }
    return AppPalette(
      dark: false,
      accent: accent,
      accentStrong: strong,
      accentText: text,
      accentSoft: accent.withValues(alpha: 0.13),
      teal: const Color(0xFF0F766E),
      tealSoft: const Color(0xFF0F766E).withValues(alpha: 0.12),
      danger: const Color(0xFFB43C31),
      ink: const Color(0xFF10242E),
      muted: const Color(0xFF4A606B),
      faded: const Color(0xFF637682),
      bgTop: const Color(0xFFE7F0F3),
      bgBottom: const Color(0xFFF5F1EA),
      orb1: const Color(0xFF28B9A7).withValues(alpha: 0.36),
      orb2: const Color(0xFFFF884C).withValues(alpha: 0.30),
      orb3: const Color(0xFF56A6E2).withValues(alpha: 0.34),
      cardBase: Colors.white,
      glassBorder: Colors.white.withValues(alpha: 0.78),
      fieldBg: Colors.white.withValues(alpha: 0.62),
    );
  }
}

void triggerHaptic(bool enabled, [bool heavy = false]) {
  if (!enabled) return;
  if (heavy) {
    HapticFeedback.mediumImpact();
  } else {
    HapticFeedback.selectionClick();
  }
}

class AmbientGlassBackground extends StatelessWidget {
  final AppPalette palette;
  final Widget child;

  const AmbientGlassBackground({super.key, required this.palette, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.bgTop, palette.bgBottom],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -90,
            left: -70,
            child: _Orb(color: palette.orb1, size: 280),
          ),
          Positioned(
            top: 180,
            right: -100,
            child: _Orb(color: palette.orb2, size: 290),
          ),
          Positioned(
            bottom: 80,
            left: 20,
            child: _Orb(color: palette.orb3, size: 260),
          ),
          Positioned(
            bottom: -70,
            right: -30,
            child: _Orb(color: palette.orb1.withValues(alpha: 0.24), size: 230),
          ),
          child,
        ],
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  final Color color;
  final double size;

  const _Orb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final AppPalette palette;
  final GlassSettings glass;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double? alphaOverride;

  const GlassCard({
    super.key,
    required this.palette,
    required this.glass,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
    this.alphaOverride,
  });

  @override
  Widget build(BuildContext context) {
    final sigma = glass.blur.clamp(0.0, 36.0);
    final alpha = (alphaOverride ?? glass.opacity).clamp(0.28, 0.94);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: palette.dark
                ? Colors.black.withValues(alpha: 0.34)
                : const Color(0xFF102A36).withValues(alpha: 0.09),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              color: palette.cardBase.withValues(alpha: alpha),
              border: Border.all(color: palette.glassBorder, width: 1.15),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class GlassBottomNav extends StatelessWidget {
  final AppPalette palette;
  final GlassSettings glass;
  final int currentIndex;
  final int historyCount;
  final ValueChanged<int> onTap;

  const GlassBottomNav({
    super.key,
    required this.palette,
    required this.glass,
    required this.currentIndex,
    required this.historyCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      (icon: Icons.calculate_rounded, label: 'Ride'),
      (icon: Icons.history_rounded, label: 'History'),
      (icon: Icons.show_chart_rounded, label: 'Trends'),
      (icon: Icons.local_gas_station_rounded, label: 'Pumps'),
      (icon: Icons.auto_awesome_rounded, label: 'Glass'),
    ];
    final sigma = (glass.blur + 6).clamp(6.0, 40.0);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Container(
          height: 70,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: palette.dark
                    ? Colors.black.withValues(alpha: 0.45)
                    : const Color(0xFF0A2430).withValues(alpha: 0.18),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  color: palette.cardBase.withValues(alpha: (glass.opacity + 0.14).clamp(0.55, 0.92)),
                  border: Border.all(color: palette.glassBorder, width: 1.2),
                ),
                child: Row(
                  children: List.generate(items.length, (i) {
                    final active = i == currentIndex;
                    final item = items[i];
                    return Expanded(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () {
                            triggerHaptic(glass.haptics);
                            onTap(i);
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  color: active ? palette.accentSoft : Colors.transparent,
                                ),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Icon(
                                      item.icon,
                                      size: 21,
                                      color: active ? palette.accentText : palette.muted,
                                    ),
                                    if (i == 1 && historyCount > 0)
                                      Positioned(
                                        top: -5,
                                        right: -10,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: palette.accent,
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            historyCount > 99 ? '99+' : '$historyCount',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                                  color: active ? palette.accentText : palette.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlassPillButton extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final IconData? icon;
  final bool primary;
  final bool danger;
  final VoidCallback? onPressed;

  const GlassPillButton({
    super.key,
    required this.palette,
    required this.label,
    this.icon,
    this.primary = false,
    this.danger = false,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final bg = primary
        ? palette.accent
        : danger
            ? palette.danger.withValues(alpha: 0.14)
            : palette.fieldBg;
    final fg = primary
        ? Colors.white
        : danger
            ? palette.danger
            : palette.ink;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onPressed,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: primary
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [palette.accent, palette.accentStrong],
                  )
                : null,
            color: primary ? null : bg,
            border: primary ? null : Border.all(color: palette.glassBorder, width: 1.1),
            boxShadow: primary
                ? [
                    BoxShadow(
                      color: palette.accent.withValues(alpha: 0.32),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 7),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required AppPalette palette,
  required GlassSettings glass,
  required String title,
  required Widget child,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: palette.dark ? 0.62 : 0.36),
    builder: (ctx) {
      final bottom = MediaQuery.of(ctx).viewInsets.bottom;
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: (glass.blur + 6).clamp(8.0, 40.0),
            sigmaY: (glass.blur + 6).clamp(8.0, 40.0),
          ),
          child: Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.88),
            padding: EdgeInsets.fromLTRB(20, 12, 20, 22 + bottom),
            decoration: BoxDecoration(
              color: palette.cardBase.withValues(alpha: (glass.opacity + 0.18).clamp(0.76, 0.94)),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              border: Border.all(color: palette.glassBorder, width: 1.2),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4.5,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: palette.muted.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: palette.ink),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: Icon(Icons.close_rounded, color: palette.muted),
                        style: IconButton.styleFrom(backgroundColor: palette.fieldBg),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  child,
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class TrendPoint {
  final String label;
  final double value;
  const TrendPoint(this.label, this.value);
}

class TrendChartPainter extends CustomPainter {
  final List<TrendPoint> points;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;
  final Color dotFill;
  final bool beginAtZero;

  TrendChartPainter({
    required this.points,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
    required this.dotFill,
    required this.beginAtZero,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const leftPad = 8.0;
    const rightPad = 8.0;
    const topPad = 16.0;
    const bottomPad = 28.0;
    final chartW = size.width - leftPad - rightPad;
    final chartH = size.height - topPad - bottomPad;

    final values = points.map((p) => p.value).toList();
    double minVal = beginAtZero ? 0 : values.reduce(math.min);
    double maxVal = values.reduce(math.max);
    if ((maxVal - minVal).abs() < 0.001) {
      minVal = math.max(0, minVal - 1);
      maxVal = maxVal + 1;
    } else {
      final pad = (maxVal - minVal) * 0.14;
      if (!beginAtZero) minVal = math.max(0, minVal - pad);
      maxVal += pad;
    }

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = topPad + (chartH / 3) * i;
      canvas.drawLine(Offset(leftPad, y), Offset(leftPad + chartW, y), gridPaint);
    }

    final coords = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = points.length == 1
          ? leftPad + chartW / 2
          : leftPad + (chartW * i / (points.length - 1));
      final norm = (points[i].value - minVal) / (maxVal - minVal);
      final y = topPad + chartH - (norm * chartH);
      coords.add(Offset(x, y));
    }

    if (coords.length > 1) {
      final path = Path()..moveTo(coords.first.dx, coords.first.dy);
      for (var i = 1; i < coords.length; i++) {
        final prev = coords[i - 1];
        final curr = coords[i];
        final cx = (prev.dx + curr.dx) / 2;
        path.cubicTo(cx, prev.dy, cx, curr.dy, curr.dx, curr.dy);
      }

      final fillPath = Path.from(path)
        ..lineTo(coords.last.dx, topPad + chartH)
        ..lineTo(coords.first.dx, topPad + chartH)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [lineColor.withValues(alpha: 0.28), lineColor.withValues(alpha: 0.0)],
        ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH));
      canvas.drawPath(fillPath, fillPaint);

      final linePaint = Paint()
        ..color = lineColor
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(path, linePaint);
    }

    final dotStroke = Paint()
      ..color = lineColor
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;
    final dotCenter = Paint()..color = dotFill;

    for (final pt in coords) {
      canvas.drawCircle(pt, coords.length > 20 ? 3.2 : 5, dotCenter);
      canvas.drawCircle(pt, coords.length > 20 ? 3.2 : 5, dotStroke);
    }

    final tp = TextPainter(textDirection: TextDirection.ltr);
    final step = math.max(1, (points.length / 5).ceil());
    for (var i = 0; i < points.length; i += step) {
      tp.text = TextSpan(
        text: points[i].label,
        style: TextStyle(color: labelColor, fontSize: 10.5, fontWeight: FontWeight.w600),
      );
      tp.layout();
      final dx = (coords[i].dx - tp.width / 2).clamp(0.0, size.width - tp.width);
      tp.paint(canvas, Offset(dx, size.height - 18));
    }
  }

  @override
  bool shouldRepaint(covariant TrendChartPainter old) => true;
}
