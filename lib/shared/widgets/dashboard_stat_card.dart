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

// ════════════════════════════════════════════════════════════════════
//  ADMIN-STYLE DASHBOARD BUILDING BLOCKS (shared by Associate, Customer
//  and Employee dashboards so all portals look like the Admin dashboard)
// ════════════════════════════════════════════════════════════════════

const Color _dMaroon = Color(0xFF6B0F1A);
const Color _dDeep = Color(0xFF3A0A10);
const Color _dGold = Color(0xFFC9A24A);
const Color _dSlate = Color(0xFF7D6E6A);
const Color _dInk = Color(0xFF2B1D1F);
const Color _dLine = Color(0xFFECE3D8);

const List<String> _dMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// Parses ISO dates, dd/mm/yyyy, dd-mm-yyyy and "14 Feb 2025".
DateTime? dashboardParseDate(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  final iso = DateTime.tryParse(s);
  if (iso != null) return iso.toLocal();
  final m = RegExp(r'^(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})').firstMatch(s);
  if (m != null) return DateTime(int.parse(m.group(3)!), int.parse(m.group(2)!), int.parse(m.group(1)!));
  final t = RegExp(r'^(\d{1,2})\s+([A-Za-z]{3})[A-Za-z]*\s+(\d{4})').firstMatch(s);
  if (t != null) {
    final mi = _dMonths.indexWhere((x) => x.toLowerCase() == t.group(2)!.toLowerCase());
    if (mi >= 0) return DateTime(int.parse(t.group(3)!), mi + 1, int.parse(t.group(1)!));
  }
  return null;
}

/// "₹ 1,23,456" / "123456" -> 123456
double dashboardAmount(String v) => double.tryParse(v.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;

/// 1250000 -> "₹ 12.5 L"
String dashboardShortRupees(double v) {
  String t(double x) {
    final f = x.toStringAsFixed(x >= 100 ? 0 : (x >= 10 ? 1 : 2));
    return f.contains('.') ? f.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '') : f;
  }

  if (v >= 10000000) return '₹ ${t(v / 10000000)} Cr';
  if (v >= 100000) return '₹ ${t(v / 100000)} L';
  if (v >= 1000) return '₹ ${t(v / 1000)} K';
  return '₹ ${v.round()}';
}

/// One month on the trend chart.
class DashboardTrendPoint {
  final String label; // "Jan"
  final String fullLabel; // "Jan 2026"
  final double value;
  final int count;
  const DashboardTrendPoint(this.label, this.fullLabel, this.value, this.count);
}

/// Builds the last [months] months (oldest first) from (date, amount) entries.
List<DashboardTrendPoint> dashboardMonthlySeries(Iterable<(DateTime?, double)> entries, {int months = 12}) {
  final now = DateTime.now();
  final keys = <String>[];
  final sum = <String, double>{};
  final cnt = <String, int>{};
  for (var i = months - 1; i >= 0; i--) {
    final d = DateTime(now.year, now.month - i);
    final k = '${d.year}-${d.month}';
    keys.add(k);
    sum[k] = 0;
    cnt[k] = 0;
  }
  for (final e in entries) {
    final d = e.$1;
    if (d == null) continue;
    final k = '${d.year}-${d.month}';
    if (!sum.containsKey(k)) continue;
    sum[k] = sum[k]! + e.$2;
    cnt[k] = cnt[k]! + 1;
  }
  return [
    for (final k in keys)
      () {
        final p = k.split('-');
        final y = int.parse(p[0]);
        final mo = int.parse(p[1]);
        return DashboardTrendPoint(_dMonths[mo - 1], '${_dMonths[mo - 1]} $y', sum[k]!, cnt[k]!);
      }(),
  ];
}

Widget _dHeader(IconData icon, String title, String subtitle, {Widget? trailing}) => Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_dMaroon, _dDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: _dMaroon.withValues(alpha: 0.30), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Icon(icon, color: _dGold, size: 23),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _dMaroon, letterSpacing: -0.2)),
              const SizedBox(height: 2),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: _dSlate, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 6), trailing],
      ],
    );

BoxDecoration _dCard({Color tint = Colors.white}) => BoxDecoration(
      gradient: LinearGradient(colors: [Colors.white, tint], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: _dLine),
      boxShadow: [BoxShadow(color: _dMaroon.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 10))],
    );

// ───────────────────────── Trend (area line) chart ─────────────────────────

/// Admin "Revenue Overview" style card: segmented 3M / 6M / 12M control,
/// animated total + growth chip, smooth area line chart with tap-to-select.
class DashboardTrendCard extends StatefulWidget {
  const DashboardTrendCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.totalLabel,
    required this.points,
    this.icon = Icons.insights_rounded,
    this.countWord = 'bookings',
    this.isLoading = false,
    this.error,
    this.onRefresh,
  });

  final String title;
  final String subtitle;
  final String totalLabel; // e.g. "TOTAL BUSINESS"
  final List<DashboardTrendPoint> points; // last 12 months, oldest first
  final IconData icon;
  final String countWord;
  final bool isLoading;
  final String? error;
  final Future<void> Function()? onRefresh;

  @override
  State<DashboardTrendCard> createState() => _DashboardTrendCardState();
}

class _DashboardTrendCardState extends State<DashboardTrendCard> with SingleTickerProviderStateMixin {
  static const _tabs = [('3M', 3), ('6M', 6), ('12M', 12)];
  int _tab = 1;
  int? _active;
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();

  @override
  void didUpdateWidget(covariant DashboardTrendCard old) {
    super.didUpdateWidget(old);
    if (old.isLoading && !widget.isLoading) {
      _active = null;
      _anim.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  List<DashboardTrendPoint> get _pts {
    final n = _tabs[_tab].$2;
    final all = widget.points;
    if (all.isEmpty) return const [];
    return all.length <= n ? all : all.sublist(all.length - n);
  }

  static double _niceMax(double v) {
    if (v <= 0) return 1;
    final mag = math.pow(10, (math.log(v) / math.ln10).floor()).toDouble();
    for (final m in [1, 2, 2.5, 5, 10]) {
      if (v <= m * mag) return m * mag;
    }
    return 10 * mag;
  }

  void _pick(Offset local, double width, int n) {
    if (n == 0) return;
    const lp = 44.0, rp = 14.0;
    final step = n > 1 ? (width - lp - rp) / (n - 1) : 0.0;
    final i = step == 0 ? 0 : ((local.dx - lp) / step).round().clamp(0, n - 1);
    if (i != _active) {
      HapticFeedback.selectionClick();
      setState(() => _active = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pts = _pts;
    final total = pts.fold<double>(0, (s, p) => s + p.value);
    final count = pts.fold<int>(0, (s, p) => s + p.count);
    final idx = (_active ?? (pts.isEmpty ? 0 : pts.length - 1)).clamp(0, pts.isEmpty ? 0 : pts.length - 1);
    final active = pts.isEmpty ? null : pts[idx];
    // growth: last month vs the one before
    double? growth;
    if (pts.length >= 2) {
      final a = pts[pts.length - 2].value, b = pts.last.value;
      if (a > 0) growth = (b - a) / a * 100;
    }
    final isUp = (growth ?? 0) >= 0;
    final peak = pts.fold<double>(0, (s, p) => math.max(s, p.value));
    final maxY = _niceMax(peak * 1.1);

    return Container(
      decoration: _dCard(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _dHeader(
            widget.icon,
            widget.title,
            widget.subtitle,
            trailing: widget.onRefresh == null
                ? null
                : Material(
                    color: const Color(0xFFF8F1EF),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: widget.isLoading ? null : widget.onRefresh,
                      child: SizedBox(
                        width: 34,
                        height: 34,
                        child: widget.isLoading
                            ? const Padding(padding: EdgeInsets.all(9), child: CircularProgressIndicator(strokeWidth: 2, color: _dMaroon))
                            : Icon(widget.error == null ? Icons.refresh_rounded : Icons.cloud_off_rounded,
                                size: 18, color: widget.error == null ? _dMaroon : const Color(0xFFB4232C)),
                      ),
                    ),
                  ),
          ),
          if (widget.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Could not load live data: ${widget.error}',
                  style: const TextStyle(fontSize: 11, color: Color(0xFFB4232C), fontWeight: FontWeight.w600)),
            ),
          const SizedBox(height: 16),
          // Segmented control
          Container(
            height: 40,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F3F1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _dGold.withValues(alpha: 0.18)),
            ),
            child: LayoutBuilder(builder: (context, c) {
              final w = c.maxWidth / _tabs.length;
              return Stack(children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  left: w * _tab,
                  top: 0,
                  bottom: 0,
                  width: w,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [_dMaroon, _dDeep]),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [BoxShadow(color: _dMaroon.withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 3))],
                    ),
                  ),
                ),
                Row(
                  children: List.generate(_tabs.length, (i) {
                    final sel = i == _tab;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (i == _tab) return;
                          HapticFeedback.selectionClick();
                          setState(() {
                            _tab = i;
                            _active = null;
                          });
                          _anim.forward(from: 0);
                        },
                        child: Center(
                          child: Text(_tabs[i].$1,
                              style: TextStyle(fontSize: 12.5, fontWeight: sel ? FontWeight.w800 : FontWeight.w600, color: sel ? Colors.white : _dSlate)),
                        ),
                      ),
                    );
                  }),
                ),
              ]);
            }),
          ),
          const SizedBox(height: 18),
          // Total + growth
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.totalLabel, style: const TextStyle(fontSize: 10.5, letterSpacing: 1.1, fontWeight: FontWeight.w800, color: _dSlate)),
                const SizedBox(height: 4),
                TweenAnimationBuilder<double>(
                  key: ValueKey('$_tab-${widget.isLoading}'),
                  tween: Tween(begin: 0, end: widget.isLoading ? 0 : total),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => Text(
                    widget.isLoading ? '…' : dashboardShortRupees(v),
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: _dInk, letterSpacing: -0.5),
                  ),
                ),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              if (growth != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isUp ? const Color(0xFFE6F2EA) : const Color(0xFFFBEFEF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(isUp ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                        size: 14, color: isUp ? const Color(0xFF2F7D52) : const Color(0xFFB4232C)),
                    const SizedBox(width: 3),
                    Text('${isUp ? '+' : ''}${growth.toStringAsFixed(0)}%',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: isUp ? const Color(0xFF2F7D52) : const Color(0xFFB4232C))),
                  ]),
                ),
              const SizedBox(height: 4),
              Text('$count ${widget.countWord}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: _dSlate)),
            ]),
          ]),
          const SizedBox(height: 12),
          // Selected month tooltip
          if (active != null && !widget.isLoading)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [_dGold.withValues(alpha: 0.14), _dGold.withValues(alpha: 0.04)]),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _dGold.withValues(alpha: 0.25)),
              ),
              child: Row(children: [
                const Icon(Icons.calendar_month_rounded, size: 16, color: _dMaroon),
                const SizedBox(width: 6),
                Text(active.fullLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _dMaroon)),
                const Spacer(),
                Text(dashboardShortRupees(active.value), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: _dInk)),
                Text('  •  ${active.count} ${widget.countWord}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: _dSlate)),
              ]),
            ),
          const SizedBox(height: 10),
          SizedBox(
            height: 190,
            child: LayoutBuilder(builder: (context, c) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _pick(d.localPosition, c.maxWidth, pts.length),
                onHorizontalDragUpdate: (d) => _pick(d.localPosition, c.maxWidth, pts.length),
                child: AnimatedBuilder(
                  animation: _anim,
                  builder: (_, __) => CustomPaint(
                    size: Size(c.maxWidth, 190),
                    painter: _DashTrendPainter(
                      values: [for (final p in pts) p.value],
                      labels: [for (final p in pts) p.label],
                      maxY: maxY,
                      activeIndex: idx,
                      progress: widget.isLoading ? 0 : Curves.easeOutCubic.transform(_anim.value),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _DashTrendPainter extends CustomPainter {
  _DashTrendPainter({required this.values, required this.labels, required this.maxY, required this.activeIndex, required this.progress});
  final List<double> values;
  final List<String> labels;
  final double maxY;
  final int activeIndex;
  final double progress;

  static const lp = 44.0, rp = 14.0, tp = 12.0, bp = 26.0;

  @override
  void paint(Canvas canvas, Size size) {
    final chartW = size.width - lp - rp;
    final chartH = size.height - tp - bp;
    final baseY = tp + chartH;
    final grid = Paint()
      ..color = const Color(0xFFEDE7E5)
      ..strokeWidth = 1;
    for (var g = 0; g <= 4; g++) {
      final y = tp + chartH * (g / 4);
      var x = lp;
      while (x < size.width - rp) {
        canvas.drawLine(Offset(x, y), Offset(math.min(x + 4, size.width - rp), y), grid);
        x += 8;
      }
      final v = maxY * (1 - g / 4);
      final t = TextPainter(
        text: TextSpan(
          text: g == 4 ? '0' : dashboardShortRupees(v).replaceFirst('₹ ', ''),
          style: const TextStyle(fontSize: 10, color: Color(0xFFB8ABA5), fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, Offset(lp - t.width - 8, y - t.height / 2));
    }
    if (values.isEmpty) return;
    final step = values.length > 1 ? chartW / (values.length - 1) : 0.0;
    Offset pt(int i) => Offset(lp + step * i, tp + chartH * (1 - ((values[i] * progress) / maxY).clamp(0.0, 1.0)));

    // x labels
    for (var i = 0; i < labels.length; i++) {
      if (labels.length > 6 && i.isOdd && i != activeIndex) continue;
      final t = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
              fontSize: 10.5,
              color: i == activeIndex ? _dMaroon : const Color(0xFFB8ABA5),
              fontWeight: i == activeIndex ? FontWeight.w900 : FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, Offset(pt(i).dx - t.width / 2, baseY + 8));
    }

    final line = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 0; i < values.length - 1; i++) {
      final a = pt(i), b = pt(i + 1);
      final mx = (a.dx + b.dx) / 2;
      line.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    final rect = Rect.fromLTWH(lp, tp, chartW, chartH);
    final area = Path.from(line)
      ..lineTo(pt(values.length - 1).dx, baseY)
      ..lineTo(pt(0).dx, baseY)
      ..close();
    canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_dMaroon.withValues(alpha: 0.22), _dGold.withValues(alpha: 0.08), Colors.white.withValues(alpha: 0)],
            stops: const [0, 0.55, 1],
          ).createShader(rect));
    canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..color = _dMaroon.withValues(alpha: 0.12)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..shader = const LinearGradient(colors: [_dMaroon, Color(0xFF9B2335), _dGold]).createShader(rect));

    final sel = pt(activeIndex.clamp(0, values.length - 1));
    final guide = Paint()
      ..color = _dGold.withValues(alpha: 0.7)
      ..strokeWidth = 1.4;
    var gy = sel.dy + 10;
    while (gy < baseY) {
      canvas.drawLine(Offset(sel.dx, gy), Offset(sel.dx, math.min(gy + 4, baseY)), guide);
      gy += 7;
    }
    for (var i = 0; i < values.length; i++) {
      if (i == activeIndex) continue;
      final p = pt(i);
      canvas.drawCircle(p, 4.5, Paint()..color = Colors.white);
      canvas.drawCircle(
          p,
          4.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = _dMaroon.withValues(alpha: 0.75));
    }
    canvas.drawCircle(sel, 16, Paint()..color = _dGold.withValues(alpha: 0.18));
    canvas.drawCircle(sel, 10, Paint()..color = _dGold.withValues(alpha: 0.35));
    canvas.drawCircle(sel, 7, Paint()..color = Colors.white);
    canvas.drawCircle(sel, 5, Paint()..color = _dMaroon);
  }

  @override
  bool shouldRepaint(covariant _DashTrendPainter old) =>
      old.values != values || old.activeIndex != activeIndex || old.progress != progress || old.maxY != maxY;
}

// ───────────────────────── Donut breakdown card ─────────────────────────

class DashboardBreakdownItem {
  final String label;
  final int count;
  final Color color;
  final IconData icon;
  const DashboardBreakdownItem(this.label, this.count, this.color, this.icon);
}

/// Admin "Property Status" style card: animated donut (tap a slice) + legend rows + insight strip.
class DashboardBreakdownCard extends StatefulWidget {
  const DashboardBreakdownCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.headerIcon,
    required this.centerCaption,
    required this.unitWord,
    required this.items,
    this.isLoading = false,
    this.tint = const Color(0xFFFDF3F1),
    this.trailing,
    this.onViewAll,
  });

  final String title;
  final String subtitle;
  final IconData headerIcon;
  final String centerCaption;
  final String unitWord;
  final List<DashboardBreakdownItem> items;
  final bool isLoading;
  final Color tint;
  final Widget? trailing;
  final VoidCallback? onViewAll;

  @override
  State<DashboardBreakdownCard> createState() => _DashboardBreakdownCardState();
}

class _DashboardBreakdownCardState extends State<DashboardBreakdownCard> with SingleTickerProviderStateMixin {
  int? _selected;
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();

  @override
  void didUpdateWidget(covariant DashboardBreakdownCard old) {
    super.didUpdateWidget(old);
    if (old.isLoading && !widget.isLoading) _anim.forward(from: 0);
    if (_selected != null && _selected! >= widget.items.length) _selected = null;
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _toggle(int i) {
    HapticFeedback.selectionClick();
    setState(() => _selected = _selected == i ? null : i);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final total = items.fold<int>(0, (s, e) => s + e.count);
    final top = items.isEmpty ? null : items.reduce((a, b) => a.count >= b.count ? a : b);
    return Container(
      decoration: _dCard(tint: widget.tint),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _dHeader(widget.headerIcon, widget.title, widget.subtitle, trailing: widget.trailing),
        const SizedBox(height: 20),
        LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 440;
          final donut = _donut(total);
          final legend = _legend(total);
          return wide
              ? Row(children: [donut, const SizedBox(width: 22), Expanded(child: legend)])
              : Column(children: [donut, const SizedBox(height: 20), legend]);
        }),
        if (!widget.isLoading && top != null && total > 0) ...[
          const SizedBox(height: 16),
          InkWell(
            onTap: widget.onViewAll,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [_dGold.withValues(alpha: 0.14), _dGold.withValues(alpha: 0.04)]),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _dGold.withValues(alpha: 0.25)),
              ),
              child: Row(children: [
                const Icon(Icons.auto_awesome_rounded, size: 18, color: _dMaroon),
                const SizedBox(width: 8),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(fontSize: 12, color: _dInk, fontWeight: FontWeight.w500),
                      children: [
                        const TextSpan(text: 'Top: '),
                        TextSpan(text: top.label, style: const TextStyle(fontWeight: FontWeight.w800, color: _dMaroon)),
                        TextSpan(text: ' • ${top.count} ${widget.unitWord} (${(top.count / total * 100).toStringAsFixed(0)}%)'),
                      ],
                    ),
                  ),
                ),
                if (widget.onViewAll != null) ...[
                  const Text('View all', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _dMaroon)),
                  const Icon(Icons.arrow_forward_rounded, size: 16, color: _dMaroon),
                ],
              ]),
            ),
          ),
        ],
      ]),
    );
  }

  Widget _donut(int total) {
    const size = 170.0;
    final sel = _selected;
    final selItem = sel != null && sel < widget.items.length ? widget.items[sel] : null;
    final centerValue = widget.isLoading ? '…' : '${selItem?.count ?? total}';
    final caption = selItem?.label ?? 'Total ${widget.centerCaption}';
    final pct = selItem != null && total > 0 ? '${(selItem.count / total * 100).toStringAsFixed(0)}%' : null;
    return SizedBox(
      width: size,
      height: size,
      child: GestureDetector(
        onTapUp: (d) {
          if (total == 0) return;
          final o = d.localPosition - const Offset(size / 2, size / 2);
          final r = o.distance;
          if (r < size / 2 - 34 || r > size / 2) return;
          var angle = math.atan2(o.dy, o.dx) + math.pi / 2;
          if (angle < 0) angle += 2 * math.pi;
          var acc = 0.0;
          for (var i = 0; i < widget.items.length; i++) {
            acc += widget.items[i].count / total * 2 * math.pi;
            if (angle <= acc) {
              _toggle(i);
              break;
            }
          }
        },
        child: AnimatedBuilder(
          animation: _anim,
          builder: (context, _) {
            final t = Curves.easeOutCubic.transform(_anim.value);
            return Stack(alignment: Alignment.center, children: [
              CustomPaint(
                size: const Size(size, size),
                painter: _DashDonutPainter(
                  values: widget.items.map((e) => e.count.toDouble()).toList(),
                  colors: widget.items.map((e) => e.color).toList(),
                  progress: widget.isLoading ? 0 : t,
                  selected: sel,
                ),
              ),
              Container(
                width: size - 64,
                height: size - 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [BoxShadow(color: _dMaroon.withValues(alpha: 0.10), blurRadius: 14, offset: const Offset(0, 4))],
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(centerValue,
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: selItem?.color ?? _dInk, letterSpacing: -0.5, height: 1.1)),
                  const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(caption,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _dSlate, height: 1.2)),
                  ),
                  if (pct != null)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                      decoration: BoxDecoration(color: selItem!.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                      child: Text(pct, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: selItem.color)),
                    ),
                ]),
              ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _legend(int total) {
    return Column(
      children: List.generate(widget.items.length, (i) {
        final it = widget.items[i];
        final pct = total > 0 ? it.count / total : 0.0;
        final isSel = _selected == i;
        final dim = _selected != null && !isSel;
        return Padding(
          padding: EdgeInsets.only(bottom: i == widget.items.length - 1 ? 0 : 8),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: dim ? 0.5 : 1,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _toggle(i),
                onLongPress: widget.onViewAll,
                borderRadius: BorderRadius.circular(16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: isSel ? it.color.withValues(alpha: 0.08) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isSel ? it.color.withValues(alpha: 0.55) : _dLine, width: isSel ? 1.4 : 1),
                    boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 6, offset: Offset(0, 2))],
                  ),
                  child: Column(children: [
                    Row(children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [it.color.withValues(alpha: 0.22), it.color.withValues(alpha: 0.08)]),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(it.icon, size: 18, color: it.color),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(it.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _dInk))),
                      Text(widget.isLoading ? '–' : '${it.count}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _dMaroon)),
                      const SizedBox(width: 6),
                      Container(
                        width: 44,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        decoration: BoxDecoration(color: it.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                        child: Text('${(pct * 100).toStringAsFixed(0)}%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: it.color)),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    AnimatedBuilder(
                      animation: _anim,
                      builder: (context, _) {
                        final t = Curves.easeOutCubic.transform(_anim.value);
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Stack(children: [
                            Container(height: 6, color: const Color(0xFFF1ECEA)),
                            FractionallySizedBox(
                              widthFactor: (pct * t).clamp(0.0, 1.0),
                              child: Container(
                                height: 6,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: [it.color.withValues(alpha: 0.65), it.color]),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ]),
                        );
                      },
                    ),
                  ]),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _DashDonutPainter extends CustomPainter {
  _DashDonutPainter({required this.values, required this.colors, required this.progress, this.selected});
  final List<double> values;
  final List<Color> colors;
  final double progress;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    const stroke = 20.0;
    final radius = size.width / 2 - stroke / 2 - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = const Color(0xFFF1ECEA));
    final total = values.fold<double>(0, (s, v) => s + v);
    if (total <= 0 || progress <= 0) return;
    const gap = 0.06;
    var start = -math.pi / 2;
    final full = 2 * math.pi * progress;
    for (var i = 0; i < values.length; i++) {
      if (values[i] <= 0) continue;
      final sweep = values[i] / total * full;
      final isSel = selected == i;
      final dim = selected != null && !isSel;
      final w = isSel ? stroke + 8 : stroke;
      final color = dim ? colors[i].withValues(alpha: 0.30) : colors[i];
      final eff = (sweep - gap).clamp(0.001, 2 * math.pi);
      if (isSel) {
        canvas.drawArc(
            rect,
            start + gap / 2,
            eff,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = w + 6
              ..strokeCap = StrokeCap.round
              ..color = colors[i].withValues(alpha: 0.25)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      }
      canvas.drawArc(
          rect,
          start + gap / 2,
          eff,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = w
            ..strokeCap = StrokeCap.round
            ..shader = SweepGradient(startAngle: start, endAngle: start + sweep, colors: [color.withValues(alpha: dim ? 0.30 : 0.75), color])
                .createShader(rect));
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DashDonutPainter old) => old.progress != progress || old.selected != selected || old.values != values;
}

// ───────────────────────── Recent activity list card ─────────────────────────

class DashboardListItem {
  final String title;
  final String subtitle;
  final String amount;
  final String status;
  final String date;
  final IconData icon;
  const DashboardListItem({
    required this.title,
    this.subtitle = '',
    this.amount = '',
    this.status = '',
    this.date = '',
    this.icon = Icons.receipt_long_rounded,
  });
}

/// (foreground, background, icon) for a status word.
(Color, Color, IconData) dashboardStatusStyle(String status) {
  final l = status.toLowerCase();
  if (l.contains('cancel') || l.contains('reject') || l.contains('absent')) {
    return (const Color(0xFFB4232C), const Color(0xFFFBEFEF), Icons.cancel_rounded);
  }
  if (l.contains('pending') || l.contains('hold') || l.contains('due') || l.contains('late')) {
    return (const Color(0xFFB7832F), const Color(0xFFFBF3E4), Icons.hourglass_top_rounded);
  }
  if (l.contains('process') || l.contains('registry') || l.contains('review') || l.contains('team')) {
    return (const Color(0xFF3F5E78), const Color(0xFFE6ECF2), Icons.autorenew_rounded);
  }
  if (l.contains('confirm') || l.contains('book') || l.contains('active') || l.contains('complet') || l.contains('paid') ||
      l.contains('sold') || l.contains('approv') || l.contains('present') || l.contains('self') || l.contains('regist')) {
    return (const Color(0xFF2F7D52), const Color(0xFFE6F2EA), Icons.verified_rounded);
  }
  return (const Color(0xFF5E4E4A), const Color(0xFFF6F0E8), Icons.info_rounded);
}

/// Admin "Recent Bookings" style card with a dark summary strip and tile list.
class DashboardListCard extends StatelessWidget {
  const DashboardListCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.items,
    this.icon = Icons.receipt_long_rounded,
    this.summary = const [],
    this.isLoading = false,
    this.emptyText = 'Nothing to show yet',
    this.onViewAll,
    this.onItemTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<DashboardListItem> items;
  final List<(String, String)> summary; // dark strip: (label, value)
  final bool isLoading;
  final String emptyText;
  final VoidCallback? onViewAll;
  final void Function(int index)? onItemTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _dCard(tint: const Color(0xFFFBF7F2)),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _dHeader(
          icon,
          title,
          subtitle,
          trailing: onViewAll == null
              ? null
              : TextButton(
                  onPressed: onViewAll,
                  style: TextButton.styleFrom(foregroundColor: _dMaroon, padding: const EdgeInsets.symmetric(horizontal: 8)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('View all', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                    Icon(Icons.arrow_forward_rounded, size: 16),
                  ]),
                ),
        ),
        if (summary.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_dMaroon, _dDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: _dMaroon.withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 6))],
            ),
            child: Row(children: [
              for (var i = 0; i < summary.length; i++) ...[
                if (i > 0) Container(width: 1, height: 30, color: Colors.white24),
                Expanded(
                  child: Column(children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(isLoading ? '…' : summary[i].$2,
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
                    ),
                    const SizedBox(height: 2),
                    Text(summary[i].$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFFF3E3B5), fontSize: 10.5, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ],
            ]),
          ),
        ],
        const SizedBox(height: 14),
        if (isLoading && items.isEmpty)
          for (var i = 0; i < 3; i++)
            Container(
              height: 64,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(color: const Color(0xFFF4EEEA), borderRadius: BorderRadius.circular(16)),
            )
        else if (items.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 26),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _dLine)),
            child: Column(children: [
              const Icon(Icons.inbox_outlined, size: 36, color: _dGold),
              const SizedBox(height: 6),
              Text(emptyText, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _dSlate)),
            ]),
          )
        else
          for (var i = 0; i < items.length; i++) _tile(items[i], i),
      ]),
    );
  }

  Widget _tile(DashboardListItem b, int i) {
    final st = dashboardStatusStyle(b.status);
    return Padding(
      padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onItemTap == null ? null : () => onItemTap!(i),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _dLine),
              boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 6, offset: Offset(0, 2))],
            ),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [_dMaroon.withValues(alpha: 0.14), _dGold.withValues(alpha: 0.14)]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(b.icon, size: 20, color: _dMaroon),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _dInk)),
                  if (b.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(b.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: _dSlate)),
                  ],
                  if (b.date.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Row(children: [
                      const Icon(Icons.event_rounded, size: 12, color: _dGold),
                      const SizedBox(width: 3),
                      Text(b.date, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _dSlate)),
                    ]),
                  ],
                ]),
              ),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                if (b.amount.isNotEmpty) Text(b.amount, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: _dMaroon)),
                if (b.status.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: st.$2, borderRadius: BorderRadius.circular(20)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(st.$3, size: 11, color: st.$1),
                      const SizedBox(width: 3),
                      Text(b.status, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: st.$1)),
                    ]),
                  ),
                ],
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
