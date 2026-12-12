import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_assets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  static const _maroon = Color(0xFF6B0F1A);
  static const _gold = Color(0xFFC9A24A);

  late final AnimationController _intro =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));

  late final AnimationController _loop = AnimationController(vsync: this, duration: const Duration(seconds: 6))
    ..repeat();

  @override
  void initState() {
    super.initState();
    _intro.forward().whenComplete(_goNext);
  }

  // KEEP the existing navigation logic of the app here.
  Future<void> _goNext() async {
    if (!mounted) return;
    context.go('/');
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  double _iv(double begin, double end, {Curve curve = Curves.easeOutCubic}) {
    final v = ((_intro.value - begin) / (end - begin)).clamp(0.0, 1.0);
    return curve.transform(v);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFDF9),
      body: AnimatedBuilder(
        animation: Listenable.merge([_intro, _loop]),
        builder: (context, _) {
          final t = _loop.value;
          final logoIn = _iv(0.0, 0.45, curve: Curves.easeOutBack);
          final fadeIn = _iv(0.0, 0.25);
          final textIn = _iv(0.40, 0.70);

          final rotY = (1 - logoIn) * 1.3 + math.sin(t * 2 * math.pi) * 0.12;
          final rotX = math.cos(t * 2 * math.pi) * 0.05;
          final float = math.sin(t * 2 * math.pi) * 6;

          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFFFFDF9), Color(0xFFFBF3E8)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0, -0.2),
                        radius: 0.6,
                        colors: [_gold.withValues(alpha: 0.18 * fadeIn), _gold.withValues(alpha: 0)],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(child: CustomPaint(painter: _SoftSparklesPainter(t: t, alpha: fadeIn))),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -40 * (1 - textIn),
                  height: 150,
                  child: Opacity(opacity: textIn, child: CustomPaint(painter: _LightSkylinePainter())),
                ),
                SafeArea(
                  child: Center(
                    child: LayoutBuilder(builder: (context, c) {
                      final logoW = math.min(260.0, c.maxWidth * 0.66);
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.translate(
                            offset: Offset(0, float * logoIn),
                            child: Opacity(
                              opacity: logoIn.clamp(0.0, 1.0),
                              child: Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.identity()
                                  ..setEntry(3, 2, 0.0015)
                                  ..rotateY(rotY)
                                  ..rotateX(rotX)
                                  ..scaleByDouble(0.8 + 0.2 * logoIn, 0.8 + 0.2 * logoIn, 1, 1),
                                child: Image.asset(AppAssets.logo, width: logoW, fit: BoxFit.contain),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Opacity(
                            opacity: logoIn.clamp(0.0, 1.0),
                            child: Transform.scale(
                              scaleX: (logoW * (0.70 - float * 0.012)) / 20,
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [_maroon.withValues(alpha: 0.20), _maroon.withValues(alpha: 0)],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 26),
                          Opacity(
                            opacity: textIn,
                            child: Transform.translate(
                              offset: Offset(0, 14 * (1 - textIn)),
                              child: Column(children: [
                                Row(mainAxisSize: MainAxisSize.min, children: [
                                  Container(width: 34 * textIn, height: 1, color: _gold.withValues(alpha: 0.7)),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.wb_sunny_rounded, size: 14, color: _gold),
                                  const SizedBox(width: 8),
                                  Container(width: 34 * textIn, height: 1, color: _gold.withValues(alpha: 0.7)),
                                ]),
                                const SizedBox(height: 10),
                                const Text(
                                  'Building Trust • Creating Homes',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontStyle: FontStyle.italic,
                                    fontWeight: FontWeight.w600,
                                    color: _maroon,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SoftSparklesPainter extends CustomPainter {
  final double t;
  final double alpha;
  _SoftSparklesPainter({required this.t, required this.alpha});

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(5);
    for (var i = 0; i < 26; i++) {
      final phase = rnd.nextDouble() * 2 * math.pi;
      final dy = math.sin(t * 2 * math.pi + phase) * 6;
      final p = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height * 0.75 + dy);
      final r = 1.0 + rnd.nextDouble() * 1.8;
      canvas.drawCircle(p, r, Paint()..color = const Color(0xFFC9A24A).withValues(alpha: (0.25 + rnd.nextDouble() * 0.35) * alpha));
    }
  }

  @override
  bool shouldRepaint(covariant _SoftSparklesPainter old) => old.t != t || old.alpha != alpha;
}

class _LightSkylinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    final base = size.height;
    final back = Paint()..color = const Color(0xFF6B0F1A).withValues(alpha: 0.05);
    var x = -10.0;
    while (x < size.width) {
      final w = 26 + rnd.nextDouble() * 34;
      final h = size.height * (0.15 + rnd.nextDouble() * 0.35);
      canvas.drawRect(Rect.fromLTWH(x, base - h, w, h), back);
      x += w + 2;
    }
    final front = Paint()..color = const Color(0xFF6B0F1A).withValues(alpha: 0.09);
    final hill = Path()
      ..moveTo(0, base - 22)
      ..quadraticBezierTo(size.width * 0.5, base - 52, size.width, base - 22)
      ..lineTo(size.width, base)
      ..lineTo(0, base)
      ..close();
    canvas.drawPath(hill, front);
    for (final p in [0.1, 0.3, 0.6, 0.85]) {
      final cx = size.width * p;
      final y = base - 22 - 26 * math.sin(math.pi * p);
      canvas.drawRect(Rect.fromLTWH(cx - 16, y - 20, 32, 22), front);
      canvas.drawPath(
        Path()
          ..moveTo(cx - 22, y - 18)
          ..lineTo(cx, y - 36)
          ..lineTo(cx + 22, y - 18)
          ..close(),
        front,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(0, base - 22)
        ..quadraticBezierTo(size.width * 0.5, base - 52, size.width, base - 22),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFC9A24A).withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
