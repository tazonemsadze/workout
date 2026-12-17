import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Tokens from the build spec's visual system (dark).
class T {
  static const bg = Color(0xFF0D0D0F);
  static const fg = Color(0xFFF4F4F2);
  static const muted = Color(0xFF8F8F98);
  static const faint = Color(0x24FFFFFF);
  static const lime = Color(0xFFD4FF3A);
  static const glass = Color(0x8C0A0A0C);
  static const orange = Color(0xFFFF4A12);
  static const amber = Color(0xFFFFD23A);
  static const violet = Color(0xFFB44BFF);

  static TextStyle number(double size, {Color color = fg}) => TextStyle(
        fontFamily: 'Geist',
        fontWeight: FontWeight.w300,
        fontSize: size,
        color: color,
        height: 1,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static const caption = TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1, color: muted);

  static ThemeData theme() {
    final base = ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: lime, brightness: Brightness.dark, primary: lime, surface: bg),
      scaffoldBackgroundColor: bg,
    );
    return base.copyWith(
      appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF141417),
        indicatorColor: lime.withValues(alpha: 0.18),
        iconTheme: WidgetStateProperty.resolveWith(
            (s) => IconThemeData(color: s.contains(WidgetState.selected) ? lime : muted)),
      ),
    );
  }
}

/// The heat glow behind the Thermal style. Grows with the session.
class ThermalBackground extends StatelessWidget {
  const ThermalBackground({super.key, required this.progress, this.child});
  final double progress;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final o = 0.35 + 0.65 * progress;
    return Container(
      color: T.bg,
      child: Stack(children: [
        Positioned.fill(child: CustomPaint(painter: _HeatPainter(o))),
        if (child != null) Positioned.fill(child: child!),
      ]),
    );
  }
}

class _HeatPainter extends CustomPainter {
  _HeatPainter(this.o);
  final double o;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    void blob(Offset c, double r, Color color, double a) {
      final p = Paint()
        ..shader = RadialGradient(colors: [color.withValues(alpha: a), color.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(c, r, p);
    }

    blob(Offset(w * 0.95, h * 0.02), w * 0.9, T.violet, 0.55 * o);
    blob(Offset(w * 0.85, h * 0.98), w * 0.95, T.orange, 0.6 * o);
    blob(Offset(w * 0.6, h * 1.02), w * 0.55, T.amber, 0.5 * o);
  }

  @override
  bool shouldRepaint(_HeatPainter old) => old.o != o;
}

/// Thin lime line with a glowing end dot.
class GlowLine extends StatelessWidget {
  const GlowLine({super.key, required this.progress, this.height = 3});
  final double progress;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height * 3,
        child: LayoutBuilder(builder: (context, c) {
          final x = math.max(height, c.maxWidth * progress);
          return Stack(alignment: Alignment.centerLeft, clipBehavior: Clip.none, children: [
            Container(height: height, decoration: BoxDecoration(color: T.faint, borderRadius: BorderRadius.circular(height))),
            Container(
              width: x,
              height: height,
              decoration: BoxDecoration(
                color: T.lime,
                borderRadius: BorderRadius.circular(height),
                boxShadow: [BoxShadow(color: T.lime.withValues(alpha: 0.7), blurRadius: 6)],
              ),
            ),
            Positioned(
              left: x - height * 1.5,
              child: Container(
                width: height * 3,
                height: height * 3,
                decoration: const BoxDecoration(
                    color: T.lime, shape: BoxShape.circle, boxShadow: [BoxShadow(color: T.lime, blurRadius: 8)]),
              ),
            ),
          ]);
        }),
      );
}

class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 22});
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: T.glass,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: child,
      );
}

class StreakDots extends StatelessWidget {
  const StreakDots({super.key, required this.streak, this.dot = 12});
  final List<bool> streak;
  final double dot;

  @override
  Widget build(BuildContext context) => Wrap(spacing: dot * 0.7, children: [
        for (var i = 0; i < streak.length; i++)
          Container(
            width: dot,
            height: dot,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: streak[i] ? T.lime : T.faint,
              border: i == streak.length - 1 ? Border.all(color: T.fg.withValues(alpha: 0.6)) : null,
              boxShadow: streak[i] ? [BoxShadow(color: T.lime.withValues(alpha: 0.6), blurRadius: 5)] : null,
            ),
          ),
      ]);
}
