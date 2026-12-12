import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class OfferCarouselSlider extends StatefulWidget {
  const OfferCarouselSlider({
    super.key,
    this.category = 'default',
  });

  final String category;

  @override
  State<OfferCarouselSlider> createState() => _OfferCarouselSliderState();
}

class _OfferCarouselSliderState extends State<OfferCarouselSlider> with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  /// Drives the auto-slide timer AND the progress bar of the active indicator.
  late final AnimationController _progress;
  static const _slideDuration = Duration(seconds: 5);

  static const _gold = Color(0xFFE9C98A);
  static const _goldDeep = Color(0xFFC9A24A);

  List<Map<String, dynamic>> _getOffersForCategory() {
    switch (widget.category.toLowerCase()) {
      case 'properties':
        return [
          {
            'title': 'Limited Festival Discount on Plots!',
            'subtitle': '✦ Save up to ₹ 1.5 Lakhs on Green Valley Enclave bookings',
            'cta': 'View Offer →',
            'path': '/admin/plots',
            'gradient': const [Color(0xFF2A060A), Color(0xFF2B1D1F), Color(0xFF5B1010), Color(0xFF6B0F1A)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.home_work_rounded,
          },
          {
            'title': '0% Brokerage on Residential Plots',
            'subtitle': '✦ Verified RERA plots with 100% instant registry',
            'cta': 'View Offer →',
            'path': '/admin/plots',
            'gradient': const [Color(0xFF2B1D1F), Color(0xFF3A0A10), Color(0xFF6B0F1A), Color(0xFF551414)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.domain_add_rounded,
          },
          {
            'title': 'Prime Highway Commercial Plots',
            'subtitle': '✦ Fast appreciation property starting ₹ 22.5 Lakhs',
            'cta': 'View Offer →',
            'path': '/admin/plots',
            'gradient': const [Color(0xFF3A0A10), Color(0xFF3A0A10), Color(0xFF6B0F1A), Color(0xFF4A0E0E)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.location_city_rounded,
          },
        ];

      case 'booking':
        return [
          {
            'title': 'Instant Booking Bonus Cashback',
            'subtitle': '✦ Book today & get ₹ 25,000 token discount',
            'cta': 'View Offer →',
            'path': '/module/Reports',
            'gradient': const [Color(0xFF3A0A10), Color(0xFF5B1010), Color(0xFF3A0A10), Color(0xFF2B1D1F)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.collections_bookmark_rounded,
          },
          {
            'title': 'Flexible Easy Installment Schemes',
            'subtitle': '✦ Zero-interest monthly installment EMI options available',
            'cta': 'View Offer →',
            'path': '/module/Reports',
            'gradient': const [Color(0xFF2B1D1F), Color(0xFF3A0A10), Color(0xFF6B0F1A), Color(0xFF551414)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.calendar_month_rounded,
          },
          {
            'title': 'Special Festive Registry Discount',
            'subtitle': '✦ Free stamp duty assistance on all confirmed bookings',
            'cta': 'View Offer →',
            'path': '/module/Reports',
            'gradient': const [Color(0xFF3A0A10), Color(0xFF3A0A10), Color(0xFF6B0F1A), Color(0xFF4A0E0E)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.receipt_long_rounded,
          },
        ];

      case 'clients':
        return [
          {
            'title': 'Refer & Earn Big Commissions!',
            'subtitle': '✦ Earn ₹ 50,000 referral bonus for every successful client',
            'cta': 'View Offer →',
            'path': '/admin/customers',
            'gradient': const [Color(0xFF2A060A), Color(0xFF2B1D1F), Color(0xFF5B1010), Color(0xFF6B0F1A)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.people_alt_rounded,
          },
          {
            'title': 'Exclusive VIP Client Consultation',
            'subtitle': '✦ Free site visit cab service for all prospective buyers',
            'cta': 'View Offer →',
            'path': '/admin/customers',
            'gradient': const [Color(0xFF2B1D1F), Color(0xFF3A0A10), Color(0xFF6B0F1A), Color(0xFF551414)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.directions_car_rounded,
          },
        ];

      case 'earnings':
        return [
          {
            'title': 'Matching Level Payout Boost',
            'subtitle': '✦ Extra 5% bonus payout on quarterly team business targets',
            'cta': 'View Offer →',
            'path': '/module/Reports',
            'gradient': const [Color(0xFF3A0A10), Color(0xFF3A0A10), Color(0xFF6B0F1A), Color(0xFF4A0E0E)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.military_tech_rounded,
          },
          {
            'title': 'Instant Payout Settlement System',
            'subtitle': '✦ Direct bank transfer within 24 hours of plot booking',
            'cta': 'View Offer →',
            'path': '/module/Reports',
            'gradient': const [Color(0xFF2A060A), Color(0xFF2B1D1F), Color(0xFF5B1010), Color(0xFF6B0F1A)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.payments_rounded,
          },
        ];

      case 'notifications':
        return [
          {
            'title': 'Stay Updated with Real-Time Alerts',
            'subtitle': '✦ Turn on push notifications for new plot launches',
            'cta': 'View Offer →',
            'path': '/notifications',
            'gradient': const [Color(0xFF2B1D1F), Color(0xFF3A0A10), Color(0xFF6B0F1A), Color(0xFF551414)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.notifications_active_rounded,
          },
          {
            'title': 'Flash Sale Alert: 24-Hour Deal!',
            'subtitle': '✦ Extra 5% off on selected corner plots in Sector 4',
            'cta': 'View Offer →',
            'path': '/admin/plots',
            'gradient': const [Color(0xFF3A0A10), Color(0xFF5B1010), Color(0xFF3A0A10), Color(0xFF2B1D1F)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.flash_on_rounded,
          },
        ];

      case 'profile':
        return [
          {
            'title': 'Complete Your KYC & Verification',
            'subtitle': '✦ Get verified associate badge and faster commission payouts',
            'cta': 'View Offer →',
            'path': '/settings',
            'gradient': const [Color(0xFF3A0A10), Color(0xFF3A0A10), Color(0xFF6B0F1A), Color(0xFF4A0E0E)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.verified_user_rounded,
          },
          {
            'title': 'Upgrade to Premium Executive Tier',
            'subtitle': '✦ Unlock higher commission slabs and dedicated support',
            'cta': 'View Offer →',
            'path': '/settings',
            'gradient': const [Color(0xFF2A060A), Color(0xFF2B1D1F), Color(0xFF5B1010), Color(0xFF6B0F1A)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.workspace_premium_rounded,
          },
        ];

      default:
        return [
          {
            'title': 'Build Your Dream Property with Ādi Shakti',
            'subtitle': '✦ Special Festival Discount: 10% Off on Green Valley Plots',
            'cta': 'View Offer →',
            'path': '/admin/plots',
            'gradient': const [Color(0xFF2A060A), Color(0xFF2B1D1F), Color(0xFF5B1010), Color(0xFF6B0F1A)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.home_work_rounded,
          },
          {
            'title': 'Exclusive Commercial Plot Launch',
            'subtitle': '✦ Prime Location Plots starting at ₹ 15 Lakhs only',
            'cta': 'View Offer →',
            'path': '/admin/plots',
            'gradient': const [Color(0xFF2B1D1F), Color(0xFF3A0A10), Color(0xFF6B0F1A), Color(0xFF551414)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.domain_add_rounded,
          },
          {
            'title': 'Earn High Rewards as Associate',
            'subtitle': '✦ Get up to 15% Matching Level Income & Payout Bonuses',
            'cta': 'View Offer →',
            'path': '/module/Reports',
            'gradient': const [Color(0xFF3A0A10), Color(0xFF3A0A10), Color(0xFF6B0F1A), Color(0xFF4A0E0E)],
            'accentColor': const Color(0xFFC9A24A),
            'icon': Icons.military_tech_rounded,
          },
        ];
    }
  }

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(vsync: this, duration: _slideDuration)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _goNext();
      })
      ..forward();
  }

  void _goNext() {
    if (!mounted || !_pageController.hasClients) return;
    final count = _getOffersForCategory().length;
    if (count < 2) return;
    _pageController.animateToPage(
      (_currentPage + 1) % count,
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOutCubic,
    );
  }

  void _pause() => _progress.stop();

  void _resume() {
    if (mounted && !_progress.isAnimating) _progress.forward();
  }

  @override
  void dispose() {
    _progress.dispose();
    _pageController.dispose();
    super.dispose();
  }

  String _tagFor(String title) {
    final t = title.toLowerCase();
    if (t.contains('launch') || t.contains('new')) return 'NEW LAUNCH';
    if (t.contains('discount') || t.contains('off') || t.contains('sale') || t.contains('cashback')) {
      return 'LIMITED OFFER';
    }
    if (t.contains('earn') || t.contains('reward') || t.contains('payout') || t.contains('commission')) {
      return 'REWARDS';
    }
    return 'EXCLUSIVE';
  }

  @override
  Widget build(BuildContext context) {
    final offers = _getOffersForCategory();

    return Listener(
      onPointerDown: (_) => _pause(),
      onPointerUp: (_) => _resume(),
      onPointerCancel: (_) => _resume(),
      child: SizedBox(
        height: 188,
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                HapticFeedback.selectionClick();
                setState(() => _currentPage = index);
                _progress.forward(from: 0);
              },
              itemCount: offers.length,
              itemBuilder: (context, index) {
                return AnimatedBuilder(
                  animation: Listenable.merge([_pageController, _progress]),
                  builder: (context, _) {
                    var delta = 0.0;
                    if (_pageController.hasClients && _pageController.position.haveDimensions) {
                      delta = (_pageController.page ?? _currentPage.toDouble()) - index;
                    } else {
                      delta = (_currentPage - index).toDouble();
                    }
                    delta = delta.clamp(-1.0, 1.0);
                    return _offerCard(offers[index], delta);
                  },
                );
              },
            ),

            // Progress indicators
            Positioned(
              left: 18,
              bottom: 12,
              child: AnimatedBuilder(
                animation: _progress,
                builder: (context, _) => Row(
                  children: List.generate(offers.length, (i) {
                    final active = i == _currentPage;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.only(right: 5),
                      width: active ? 26 : 7,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      alignment: Alignment.centerLeft,
                      child: active
                          ? FractionallySizedBox(
                        widthFactor: _progress.value.clamp(0.05, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [_goldDeep, _gold]),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      )
                          : null,
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _offerCard(Map<String, dynamic> offer, double delta) {
    final title = offer['title'] as String;
    final subtitle = (offer['subtitle'] as String).replaceFirst('✦', '').trim();
    final cta = (offer['cta'] as String).replaceAll('→', '').trim();
    final path = offer['path'] as String;
    final scale = 1 - delta.abs() * 0.06;

    // Shimmer sweep runs once at the start of every slide.
    final p = _progress.value;
    final shimmer = ((p - 0.06) / 0.30).clamp(0.0, 1.0);

    return Transform.scale(
      scale: scale,
      child: Opacity(
        opacity: (1 - delta.abs() * 0.4).clamp(0.0, 1.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: GestureDetector(
            onTap: () => context.go(path),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF3A0A10).withValues(alpha: 0.35),
                    blurRadius: 18,
                    spreadRadius: -6,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: LayoutBuilder(builder: (context, box) {
                  final photoW = box.maxWidth * 0.50;
                  return Stack(
                    children: [
                      // Deep maroon base
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF2A0709), Color(0xFF450D12), Color(0xFF5C1219)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                        ),
                      ),
                      // Soft light glow top-left
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: const Alignment(-0.7, -0.9),
                              radius: 0.9,
                              colors: [_goldDeep.withValues(alpha: 0.14), _goldDeep.withValues(alpha: 0)],
                            ),
                          ),
                        ),
                      ),

                      // Villa photo with curved gold edge (parallax)
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: 0,
                        width: photoW,
                        child: Transform.translate(
                          offset: Offset(delta * 40, 0),
                          child: ClipPath(
                            clipper: _CurveClipper(),
                            child: Image.memory(
                              _villaBytes,
                              fit: BoxFit.cover,
                              alignment: Alignment.centerRight,
                              gaplessPlayback: true,
                              filterQuality: FilterQuality.medium,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: 0,
                        width: photoW,
                        child: Transform.translate(
                          offset: Offset(delta * 40, 0),
                          child: CustomPaint(painter: _CurveEdgePainter()),
                        ),
                      ),

                      // Shimmer sweep
                      if (shimmer > 0 && shimmer < 1)
                        Positioned.fill(child: CustomPaint(painter: _ShimmerPainter(t: shimmer))),

                      // Gold border
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: _gold.withValues(alpha: 0.40), width: 1.1),
                          ),
                        ),
                      ),

                      // Text content
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: box.maxWidth * 0.54,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 13, 0, 23),
                          child: Transform.translate(
                            offset: Offset(delta * -30, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _tagPill(_tagFor(title)),
                                const SizedBox(height: 7),
                                _titleText(title, compact: box.maxWidth < 345),
                                const SizedBox(height: 5),
                                _subtitleText(subtitle, compact: box.maxWidth < 345),
                                const Spacer(),
                                _ctaButton(cta),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tagPill(String tag) => Container(
    padding: const EdgeInsets.fromLTRB(4, 3, 10, 3),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _gold.withValues(alpha: 0.85), width: 1),
      boxShadow: [BoxShadow(color: _goldDeep.withValues(alpha: 0.35), blurRadius: 8)],
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 15,
        height: 15,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [Color(0xFFF7EBC8), _goldDeep]),
        ),
        child: const Icon(Icons.star_rounded, size: 11, color: Color(0xFF3A0A10)),
      ),
      const SizedBox(width: 5),
      Text(
        tag == 'EXCLUSIVE' ? 'EXCLUSIVE OFFER' : tag,
        style: const TextStyle(color: Color(0xFFFFE6A8), fontSize: 8.5, fontWeight: FontWeight.w800, letterSpacing: 1.1),
      ),
    ]),
  );

  /// Brand name (Ādi Shakti) is shown in gold, the rest in white.
  Widget _titleText(String title, {bool compact = false}) {
    final m = RegExp(r'[ĀA]di Shakti').firstMatch(title);
    final white = TextStyle(color: Colors.white, fontSize: compact ? 13 : 14.5, fontWeight: FontWeight.w800, height: 1.2);
    final gold = white.copyWith(color: _gold, fontWeight: FontWeight.w900);
    final spans = <TextSpan>[];
    if (m == null) {
      spans.add(TextSpan(text: title));
    } else {
      spans.add(TextSpan(text: title.substring(0, m.start)));
      spans.add(TextSpan(text: title.substring(m.start, m.end), style: gold));
      spans.add(TextSpan(text: title.substring(m.end)));
    }
    return Text.rich(
      TextSpan(style: white, children: spans),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  /// Amounts like "10% Off" or "₹ 1.5 Lakhs" are highlighted in gold.
  Widget _subtitleText(String subtitle, {bool compact = false}) {
    final base = TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: compact ? 9.5 : 10.5, fontWeight: FontWeight.w500, height: 1.25);
    final hi = base.copyWith(color: _gold, fontWeight: FontWeight.w900, fontSize: compact ? 11 : 12);
    final re = RegExp(r'(₹\s?[\d.,]+(\s?(Lakhs?|Cr|Crore))?|\d+%(\s?(Off|off|OFF))?)');
    final spans = <TextSpan>[];
    var i = 0;
    for (final m in re.allMatches(subtitle)) {
      if (m.start > i) spans.add(TextSpan(text: subtitle.substring(i, m.start)));
      spans.add(TextSpan(text: subtitle.substring(m.start, m.end), style: hi));
      i = m.end;
    }
    if (i < subtitle.length) spans.add(TextSpan(text: subtitle.substring(i)));
    return Container(
      padding: const EdgeInsets.only(left: 7),
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: _goldDeep, width: 2)),
      ),
      child: Text.rich(TextSpan(style: base, children: spans), maxLines: 2, overflow: TextOverflow.ellipsis),
    );
  }

  Widget _ctaButton(String cta) => Container(
    padding: const EdgeInsets.fromLTRB(14, 5, 5, 5),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFF7EBC8), Color(0xFFE9C98A), _goldDeep],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: const Color(0xFFF7EBC8).withValues(alpha: 0.8), width: 0.8),
      boxShadow: [BoxShadow(color: _goldDeep.withValues(alpha: 0.5), blurRadius: 12, offset: const Offset(0, 3))],
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Text(cta, style: const TextStyle(color: Color(0xFF3A0A10), fontSize: 11.5, fontWeight: FontWeight.w900)),
      const SizedBox(width: 8),
      Container(
        width: 20,
        height: 20,
        decoration: const BoxDecoration(color: Color(0xFF3A0A10), shape: BoxShape.circle),
        child: const Icon(Icons.arrow_forward_rounded, size: 12, color: _gold),
      ),
    ]),
  );
}

/// Curved left edge of the villa photo.
Path _curvePath(Size s) => Path()
  ..moveTo(s.width * 0.34, 0)
  ..cubicTo(s.width * 0.14, s.height * 0.28, s.width * 0.02, s.height * 0.62, -2, s.height + 2);

class _CurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _curvePath(size)
    ..lineTo(size.width, size.height + 2)
    ..lineTo(size.width, 0)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Glowing gold line along the curved photo edge.
class _CurveEdgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = _curvePath(size);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = const Color(0xFFC9A24A).withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..shader = const LinearGradient(
          colors: [Color(0xFFF7EBC8), Color(0xFFE9C98A), Color(0xFF9C7A2E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A soft white light band that sweeps across the card.
class _ShimmerPainter extends CustomPainter {
  final double t;
  _ShimmerPainter({required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final x = -size.width * 0.4 + t * size.width * 1.8;
    final rect = Rect.fromLTWH(x, 0, size.width * 0.35, size.height);
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: 0.16), Colors.white.withValues(alpha: 0)],
      ).createShader(rect);
    canvas.save();
    canvas.translate(rect.center.dx, rect.center.dy);
    canvas.skew(-0.35, 0);
    canvas.translate(-rect.center.dx, -rect.center.dy);
    canvas.drawRect(rect, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ShimmerPainter old) => old.t != t;
}

/// Villa photo for the offer banner (embedded, so no pubspec change is needed).
final Uint8List _villaBytes = base64Decode(_villaB64);

const String _villaB64 =
    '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';