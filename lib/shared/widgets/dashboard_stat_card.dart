import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Premium animated stat card for the Admin Dashboard.
/// Touch: 3D tilt towards the finger + press-in scale + glow + haptic,
/// light "shine" sweep across the card, count-up number animation.
class DashboardStatCard extends StatefulWidget {
  const DashboardStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.growth,
    required this.icon,
    required this.gradientColors,
    required this.accentColor,
    required this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final String growth;
  final IconData icon;
  final List<Color> gradientColors;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  State<DashboardStatCard> createState() => _DashboardStatCardState();
}

class _DashboardStatCardState extends State<DashboardStatCard> with TickerProviderStateMixin {
  late final AnimationController _press; // 0 = idle, 1 = pressed
  late final AnimationController _shine; // shine sweep
  late final AnimationController _entry; // first appearance + count-up

  Offset _tilt = Offset.zero; // -1..1 in x/y
  bool _compact = false; // small cards (e.g. 4 in a row)
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _press = AnimationController(vsync: this, duration: const Duration(milliseconds: 160));
    _shine = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _entry = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();
    _entry.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) _shine.forward(from: 0);
    });
  }

  @override
  void didUpdateWidget(covariant DashboardStatCard old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _entry.forward(from: 0);
  }

  @override
  void dispose() {
    _press.dispose();
    _shine.dispose();
    _entry.dispose();
    super.dispose();
  }

  void _updateTilt(Offset local, Size size) {
    final dx = ((local.dx / size.width) * 2 - 1).clamp(-1.0, 1.0);
    final dy = ((local.dy / size.height) * 2 - 1).clamp(-1.0, 1.0);
    setState(() => _tilt = Offset(dx, dy));
  }

  void _down(TapDownDetails d, Size size) {
    HapticFeedback.lightImpact();
    _pressed = true;
    _updateTilt(d.localPosition, size);
    _press.forward();
  }

  void _release() {
    if (!_pressed) return;
    _pressed = false;
    _press.reverse();
    setState(() => _tilt = Offset.zero);
  }

  Future<void> _tap() async {
    _shine.forward(from: 0);
    HapticFeedback.selectionClick();
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (mounted) widget.onTap();
  }

  // ── Value helpers ──
  bool get _isLoading => widget.value.trim() == '...' || widget.value.trim().isEmpty;
  bool get _isError => widget.value.toLowerCase().contains('error');

  /// Splits "2.4 Cr" -> (2.4, " Cr", 1 decimal)
  (double, String, int)? _parseValue() {
    final m = RegExp(r'^\s*([0-9][0-9,]*\.?[0-9]*)(.*)$').firstMatch(widget.value);
    if (m == null) return null;
    final numStr = m.group(1)!.replaceAll(',', '');
    final n = double.tryParse(numStr);
    if (n == null) return null;
    final decimals = numStr.contains('.') ? numStr.split('.').last.length : 0;
    return (n, m.group(2) ?? '', decimals);
  }

  /// Keep every card in the brand family: gold, wine-maroon or deep burgundy.
  static List<Color> _brand(List<Color> c) {
    if (c.isEmpty) return const [Color(0xFF8B1A2B), Color(0xFF6B0F1A), Color(0xFF3A0A10)];
    final h = HSLColor.fromColor(c.first);
    if (h.hue >= 25 && h.hue <= 60 && h.saturation > 0.3) return const [Color(0xFFC9A24A), Color(0xFF9C7A2E), Color(0xFF5A3A10)];
    if (h.hue <= 15 || h.hue >= 330) return const [Color(0xFF8B1A2B), Color(0xFF6B0F1A), Color(0xFF3A0A10)];
    return const [Color(0xFF5A1420), Color(0xFF3A0A10), Color(0xFF2A060A)];
  }

  Color get _accent => const Color(0xFFF3E3B5);

  bool get _growthUp => !widget.growth.trim().startsWith('-');

  @override
  Widget build(BuildContext context) {
    final c = _brand(widget.gradientColors);
    final base = c.isNotEmpty ? c.first : const Color(0xFF6B0F1A);

    return LayoutBuilder(builder: (context, box) {
      final size = Size(box.maxWidth, box.maxHeight.isFinite ? box.maxHeight : 160);
      _compact = size.height < 140;

      return GestureDetector(
        onTapDown: (d) => _down(d, size),
        onTapUp: (_) => _release(),
        onTapCancel: _release,
        onTap: _tap,
        child: AnimatedBuilder(
          animation: Listenable.merge([_press, _shine, _entry]),
          builder: (context, _) {
            final p = Curves.easeOut.transform(_press.value);
            final entry = Curves.easeOutCubic.transform(_entry.value);
            final scale = 1 - 0.045 * p;

            final matrix = Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateX(-_tilt.dy * 0.10 * p)
              ..rotateY(_tilt.dx * 0.10 * p)
              ..scaleByDouble(scale, scale, 1, 1);

            return Opacity(
              opacity: (0.4 + 0.6 * entry).clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, (1 - entry) * 14),
                child: Transform(
                  alignment: Alignment.center,
                  transform: matrix,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: base.withValues(alpha: 0.30 + 0.25 * p),
                          blurRadius: 16 + 10 * p,
                          spreadRadius: -2,
                          offset: Offset(_tilt.dx * -6 * p, 8 - 4 * p),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: c.length >= 2 ? c : [base, base],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: -40,
                            top: -40,
                            child: _orb(130, Colors.white.withValues(alpha: 0.12)),
                          ),
                          Positioned(
                            left: -30,
                            bottom: -50,
                            child: _orb(120, _accent.withValues(alpha: 0.16)),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: size.height * 0.42,
                            child: CustomPaint(
                              painter: _SparkPainter(
                                color: Colors.white,
                                progress: entry,
                                seed: widget.title.hashCode,
                              ),
                            ),
                          ),
                          Positioned(
                            right: -10,
                            bottom: 4,
                            child: Transform.rotate(
                              angle: -0.15,
                              child: Icon(widget.icon, size: 78, color: Colors.white.withValues(alpha: 0.10)),
                            ),
                          ),
                          if (p > 0)
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    center: Alignment(_tilt.dx, _tilt.dy),
                                    radius: 0.9,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.22 * p),
                                      Colors.white.withValues(alpha: 0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          if (_shine.isAnimating)
                            Positioned.fill(
                              child: Transform.translate(
                                offset: Offset((size.width * 2.2) * _shine.value - size.width * 1.1, 0),
                                child: Transform.rotate(
                                  angle: 0.35,
                                  child: Center(
                                    child: Container(
                                      width: size.width * 0.28,
                                      height: size.height * 2,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(colors: [
                                          Colors.white.withValues(alpha: 0),
                                          Colors.white.withValues(alpha: 0.28),
                                          Colors.white.withValues(alpha: 0),
                                        ]),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.22 + 0.2 * p), width: 1.2),
                              ),
                            ),
                          ),
                          Padding(
                            padding: _compact ? const EdgeInsets.fromLTRB(12, 9, 12, 9) : const EdgeInsets.fromLTRB(14, 12, 14, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _topRow(),
                                Flexible(child: _valueBlock(entry)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
    });
  }

  Widget _orb(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );

  Widget _topRow() {
    final up = _growthUp;
    return Row(
      children: [
        Container(
          width: _compact ? 30 : 36,
          height: _compact ? 30 : 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [Colors.white.withValues(alpha: 0.35), Colors.white.withValues(alpha: 0.12)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
          ),
          child: Icon(widget.icon, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 6),
        const Spacer(),
        if (widget.growth.trim().isNotEmpty)
          Flexible(
            flex: 6,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(up ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                      size: 12, color: up ? const Color(0xFFA8D5B8) : const Color(0xFFF0B4B4)),
                  const SizedBox(width: 3),
                  Text(widget.growth,
                      style: TextStyle(
                        color: up ? const Color(0xFFA8D5B8) : const Color(0xFFF0B4B4),
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      )),
                ]),
              ),
            ),
          ),
        if (widget.growth.trim().isNotEmpty) const SizedBox(width: 6),
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.18),
          ),
          child: const Icon(Icons.arrow_outward_rounded, color: Colors.white, size: 14),
        ),
      ],
    );
  }

  Widget _valueBlock(double entry) {
    Widget valueWidget;
    if (_isLoading) {
      valueWidget = const _Shimmer(width: 70, height: 22);
    } else if (_isError) {
      valueWidget = Row(mainAxisSize: MainAxisSize.min, children: [
        const Text('— —',
            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, height: 1.1)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.cloud_off_rounded, size: 11, color: Colors.white70),
            SizedBox(width: 3),
            Text('Offline', style: TextStyle(color: Colors.white70, fontSize: 9.5, fontWeight: FontWeight.w700)),
          ]),
        ),
      ]);
    } else {
      final parsed = _parseValue();
      final text = parsed == null ? widget.value : '${(parsed.$1 * entry).toStringAsFixed(parsed.$3)}${parsed.$2}';
      valueWidget = Text(
        text,
        style: TextStyle(
          color: Colors.white,
          fontSize: _compact ? 20 : 24,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.3,
          height: 1.1,
          shadows: const [Shadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2))],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: valueWidget),
        SizedBox(height: _compact ? 2 : 4),
        Text(widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
        const SizedBox(height: 1),
        Row(children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: _accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(widget.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 10, fontWeight: FontWeight.w600)),
          ),
        ]),
      ],
    );
  }
}

/// Soft decorative wave line at the bottom of the card.
class _SparkPainter extends CustomPainter {
  final Color color;
  final double progress;
  final int seed;
  _SparkPainter({required this.color, required this.progress, required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    const n = 7;
    final pts = List.generate(n, (i) {
      final x = size.width * i / (n - 1);
      final trend = 0.75 - 0.45 * (i / (n - 1));
      final y = size.height * (trend + (rnd.nextDouble() - 0.5) * 0.25);
      return Offset(x, size.height - (size.height - y) * progress);
    });

    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final a = pts[i], b = pts[i + 1];
      final mx = (a.dx + b.dx) / 2;
      line.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.16), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant _SparkPainter old) => old.progress != progress || old.seed != seed;
}

/// Simple shimmer placeholder used while the value is loading.
class _Shimmer extends StatefulWidget {
  const _Shimmer({required this.width, required this.height});
  final double width;
  final double height;

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: LinearGradient(
            begin: Alignment(-1 + 2 * _c.value - 0.6, 0),
            end: Alignment(-1 + 2 * _c.value + 0.6, 0),
            colors: [
              Colors.white.withValues(alpha: 0.18),
              Colors.white.withValues(alpha: 0.45),
              Colors.white.withValues(alpha: 0.18),
            ],
          ),
        ),
      ),
    );
  }
}
