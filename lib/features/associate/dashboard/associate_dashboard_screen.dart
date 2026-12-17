import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/storage/session_storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/dashboard_stat_card.dart';
import '../../../shared/widgets/offer_carousel_slider.dart';
import '../../../admin_associate_models/associate_model.dart';
import '../../../admin_associate_services/associate_service.dart';
import '../../admin/common/widgets/admin_drawer.dart';
import '../../shared/presentation/notifications_screen.dart';
import '../common/widgets/associate_bottom_nav_bar.dart';
import '../common/widgets/associate_drawer.dart';
import '../accounts_payout/services/payout_service.dart';
import '../business_bookings/models/booking_model.dart';
import '../business_bookings/services/booking_service.dart';
import '../business_bookings/services/business_report_service.dart';
import '../common/associate_api.dart';
import '../profile/services/associate_profile_service.dart';
import '../team/models/associate_team_member_model.dart';
import '../team/services/associate_team_service.dart';

class AssociateDashboardScreen extends StatefulWidget {
  const AssociateDashboardScreen({super.key});

  @override
  State<AssociateDashboardScreen> createState() => _AssociateDashboardScreenState();
}

class _AssociateDashboardScreenState extends State<AssociateDashboardScreen> {
  String _associateLevel = '...';
  String _associateName = '';
  AssociateRecord? _me; // my own registration record
  int _directCount = 0;
  int _downlineCount = 0;
  String _totalBusiness = '0.00';
  bool _isLoadingLevel = true;

  final double _monthlyTarget = 500000;
  double _monthlyAchieved = 0;
  List<String> _recentActivities = const [];

  // Payout figures (live from monthly payouts + advances)
  String _levelIncome = '0';
  String _tds = '0';
  String _adminCharge = '0';
  String _netAmount = '0';
  String _advance = '0.00';

  @override
  void initState() {
    super.initState();
    NotificationStore.unreadCount.addListener(_onNotificationsChanged);
    NotificationStore.load();
    _loadAssociateProfile();
  }

  void _onNotificationsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    NotificationStore.unreadCount.removeListener(_onNotificationsChanged);
    super.dispose();
  }

  Future<void> _loadAssociateProfile() async {
    setState(() => _isLoadingLevel = true);
    try {
      final userId = await SessionStorage.getUserId();
      final savedName = ((await SessionStorage.getUserName()) ?? '').trim();
      if (savedName.isNotEmpty) _associateName = savedName;
      if (userId != null && userId.isNotEmpty) {
        // 1. My own record from backend – use it ONLY if the ID really matches
        try {
          final ownRecord = await AssociateService.fetchAssociateById(userId);
          if (ownRecord != null &&
              (ownRecord.loginId.trim().isEmpty ||
                  ownRecord.loginId.trim().toUpperCase() == userId.trim().toUpperCase())) {
            _me = ownRecord;
            if (ownRecord.fullName.trim().isNotEmpty) _associateName = ownRecord.fullName.trim();
            _associateLevel = formatDesignationDisplay(ownRecord.designation);
            if (ownRecord.networkBusiness.isNotEmpty) {
              _totalBusiness = ownRecord.networkBusiness;
            }
          }
        } catch (_) {}

        // 2. Profile API (name + designation)
        if (_associateLevel == '...' || _associateName.isEmpty) {
          try {
            final profile = await AssociateProfileService.fetchProfile();
            final full = '${profile.firstName} ${profile.lastName}'.trim();
            if (_associateName.isEmpty && full.isNotEmpty) _associateName = full;
            if (_associateLevel == '...' && profile.designation.trim().isNotEmpty) {
              _associateLevel = formatDesignationDisplay(profile.designation);
            }
          } catch (_) {}
        }

        // 2b. Still no record -> find MY registration in the associate lists (exact ID match)
        if (_me == null) {
          try {
            final lists = await Future.wait([
              AssociateService.fetchLevelAssociates().catchError((_) => <AssociateRecord>[]),
              AssociateService.fetchDirectAssociates().catchError((_) => <AssociateRecord>[]),
            ]);
            final me = userId.trim().toUpperCase();
            for (final list in lists) {
              for (final a in list) {
                if (_me == null && a.loginId.trim().toUpperCase() == me) _me = a;
              }
            }
            if (_me != null) {
              if (_me!.fullName.trim().isNotEmpty) _associateName = _me!.fullName.trim();
              if (_associateLevel == '...' && _me!.designation.trim().isNotEmpty) {
                _associateLevel = formatDesignationDisplay(_me!.designation);
              }
            }
          } catch (_) {}
        }

        // Save the real name so header avatar, drawer & profile sheet show it
        if (_associateName.isNotEmpty) {
          await SessionStorage.saveUserName(_associateName);
        }

        // 3 + 4. Direct & downline team (members whose sponsor chain leads to me)
        List<AssociateTeamMemberModel> directs = const [];
        List<AssociateTeamMemberModel> downline = const [];
        try {
          final team = await Future.wait([
            AssociateTeamService.fetchDirect(force: true),
            AssociateTeamService.fetchDownline(),
          ]);
          directs = team[0];
          downline = team[1];
          _directCount = directs.length;
          _downlineCount = downline.length;
        } catch (_) {}
        if (mounted) setState(() {});

        // 5. Business (self + team bookings) and this month's achievement
        final now = DateTime.now();
        final monthStart = DateTime(now.year, now.month, 1);
        List<BookingModel> monthBookings = const [];
        try {
          final reportF = BusinessReportService.fetchBusinessReport();
          final monthF = BookingService.fetchBookings(fromDate: monthStart, toDate: now);
          final report = await reportF;
          final month = await monthF;
          final total = report.totalCombinedBusiness;
          if (_amount(total) > 0 || _amount(_totalBusiness) == 0) _totalBusiness = total;
          monthBookings = month
              .where((b) => !b.status.toLowerCase().contains('cancel') && !b.status.toLowerCase().contains('reject'))
              .toList();
          _monthlyAchieved = monthBookings.fold<double>(0, (t, b) => t + _amount(b.totalAmount));
        } catch (_) {}

        // 6. Payout figures
        try {
          final t = await PayoutService.fetchTotals();
          _levelIncome = AssociateApi.rupees(t['levelIncome'] ?? 0);
          _tds = AssociateApi.rupees(t['tds'] ?? 0);
          _adminCharge = AssociateApi.rupees(t['adminCharges'] ?? 0);
          _netAmount = AssociateApi.rupees(t['netPayable'] ?? 0);
          _advance = AssociateApi.rupees(t['advance'] ?? 0);
        } catch (_) {}

        // 7. Recent activity: this month's bookings + direct team members
        final acts = <String>[
          for (final b in monthBookings.take(4))
            '${b.isSelf ? 'Booking' : 'Team booking'} ${b.bookingNo} • ${[b.siteName, if (b.plotNo.isNotEmpty) 'Plot ${b.plotNo}'].where((x) => x.isNotEmpty).join(', ')} • ${b.totalAmount}',
          for (final m in directs.take(3))
            'Direct member ${m.memberName.isEmpty ? m.associateId : m.memberName} (${m.associateId})${m.joiningDate.isNotEmpty ? ' joined ${m.joiningDate}' : ''}',
        ];
        _recentActivities = acts;
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      if (_associateLevel == '...') _associateLevel = 'Associate';
      _isLoadingLevel = false;
    });
  }

  static double _amount(String v) => double.tryParse(v.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;

  void _showProfileModal(BuildContext context) {
    showPremiumProfileSheet(
      context,
      roleLabel: 'Associate',
      fallbackName: 'Associate',
      extraInfo: _associateLevel == '...' ? '' : _associateLevel,
      actions: const [
        PremiumProfileAction(Icons.manage_accounts_outlined, 'Account Settings', 'Edit profile photo & change password', '/settings'),
        PremiumProfileAction(Icons.notifications_none_rounded, 'Notifications', 'Bookings, payouts & updates', '/notifications'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AssociateDrawer(),
      appBar: _PremiumTopBar(
        portalLabel: 'ASSOCIATE',
        pageTitle: null,
        fallbackInitials: 'AY',
        notificationCount: NotificationStore.unreadCount.value,
        onBellTap: () => context.go('/notifications'),
        onAvatarTap: () => _showProfileModal(context),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            // KYC Alert Warning Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF2F2),
                borderRadius: BorderRadius.circular(10),
                border: const Border(
                  left: BorderSide(color: AppColors.maroon, width: 4),
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Note: Please update your KYC Details, otherwise your payout will not be released.',
                    style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon, fontSize: 13),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'नोट: कृपया अपना KYC अपडेट करें अन्यथा आपका भुगतान जारी नहीं किया जाएगा।',
                    style: TextStyle(color: AppColors.maroon, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 5-Second Auto-Sliding Offers Banner
            const OfferCarouselSlider(),
            const SizedBox(height: 16),

            // Statistic Cards with Dynamic Rank & Live Backend Data Binding
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth > 700 ? 4 : 2;
                return GridView.count(
                  crossAxisCount: columns,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: constraints.maxWidth > 700 ? 1.5 : 1.22,
                  children: [
                    // 1. FIRST CARD: DYNAMIC RANK & COMMISSION (Glow + Metallic Gold Gradient Text + Shimmer)
                    _GlowRankCard(
                      rankDisplay: _associateLevel,
                      isLoading: _isLoadingLevel,
                      onTap: () => context.go('/associate/module/My%20Team/Binary%20Tree%20View'),
                    ),

                    // 2. TOTAL DIRECT (Bound to live direct team count)
                    _AssociatePortalCard(
                      title: 'TOTAL DIRECT',
                      subtitle: 'Direct Associates',
                      value: '$_directCount',
                      gradientColors: const [
                        Color(0xFF8E1B22),
                        Color(0xFF6B0F1A),
                        Color(0xFF3A0A10),
                      ],
                      icon: Icons.person_add_alt_1_outlined,
                      onTap: () => context.go('/associate/module/My%20Team/Direct%20List'),
                    ),

                    // 3. TOTAL DOWNLINE (Bound to live downline team count)
                    _AssociatePortalCard(
                      title: 'TOTAL DOWNLINE',
                      subtitle: 'Downline Team',
                      value: '$_downlineCount',
                      gradientColors: const [
                        Color(0xFFB7832F),
                        Color(0xFFB7832F),
                        Color(0xFF8A6420),
                      ],
                      icon: Icons.account_tree_outlined,
                      onTap: () => context.go('/associate/module/My%20Team/Downline%20List'),
                    ),

                    // 4. TOTAL BUSINESS (Bound to live team volume)
                    _AssociatePortalCard(
                      title: 'TOTAL BUSINESS',
                      subtitle: 'Team Volume',
                      value: _totalBusiness,
                      gradientColors: const [
                        Color(0xFF3F5E78),
                        Color(0xFF3F5E78),
                        Color(0xFF3A0A10),
                      ],
                      icon: Icons.payments_outlined,
                      onTap: () => context.go('/associate/module/Business%20%26%20Bookings/Business%20Report'),
                    ),

                    // 5. LEVEL INCOME
                    _AssociatePortalCard(
                      title: 'LEVEL INCOME',
                      subtitle: 'Rank Commission',
                      value: _levelIncome,
                      gradientColors: const [
                        Color(0xFF7A4A7E),
                        Color(0xFF7A4A7E),
                        Color(0xFF7A4A7E),
                      ],
                      icon: Icons.trending_up_rounded,
                      onTap: () => context.go('/associate/module/Account%20%26%20Payout/Payout%20Ledger'),
                    ),

                    // 6. TDS
                    _AssociatePortalCard(
                      title: 'TDS',
                      subtitle: 'Tax Deduction',
                      value: _tds,
                      gradientColors: const [
                        Color(0xFF5E4E4A),
                        Color(0xFF2B1D1F),
                        Color(0xFF2B1D1F),
                      ],
                      icon: Icons.receipt_long_outlined,
                      onTap: () => context.go('/associate/module/Account%20%26%20Payout/Payout%20Report'),
                    ),

                    // 7. ADMIN CHARGE
                    _AssociatePortalCard(
                      title: 'ADMIN CHARGE',
                      subtitle: 'Service Fee',
                      value: _adminCharge,
                      gradientColors: const [
                        Color(0xFF8B1A2B),
                        Color(0xFF8B1A2B),
                        Color(0xFF3A0A10),
                      ],
                      icon: Icons.admin_panel_settings_outlined,
                      onTap: () => context.go('/associate/module/Account%20%26%20Payout/Payout%20Report'),
                    ),

                    // 8. NET AMOUNT
                    _AssociatePortalCard(
                      title: 'NET AMOUNT',
                      subtitle: 'Net Earnings',
                      value: _netAmount,
                      gradientColors: const [
                        Color(0xFFB7832F),
                        Color(0xFFB7832F),
                        Color(0xFF8A6420),
                      ],
                      icon: Icons.account_balance_wallet_outlined,
                      onTap: () => context.go('/associate/module/Account%20%26%20Payout/Payout%20Request'),
                    ),

                    // 9. ADVANCE PAYMENT
                    _AssociatePortalCard(
                      title: 'ADVANCE PAYMENT',
                      subtitle: 'Advance Records',
                      value: _advance,
                      gradientColors: const [
                        Color(0xFF3F5E78),
                        Color(0xFF3F5E78),
                        Color(0xFF2A060A),
                      ],
                      icon: Icons.price_check_outlined,
                      onTap: () => context.go('/associate/module/Account%20%26%20Payout/Advance%20Payment%20List'),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // Monthly Target & Recent Activity Card Section
            _MonthlyTargetActivityCard(
              targetAmount: _monthlyTarget,
              achievedAmount: _monthlyAchieved,
              recentActivities: _recentActivities,
            ),
            const SizedBox(height: 36),

            // Brand Footer (Logo)
            const _DashboardBrandFooter(portalName: 'Associate Portal'),
            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: const AssociateBottomNavBar(),
    );
  }
}

class _GlowRankCard extends StatefulWidget {
  const _GlowRankCard({
    required this.rankDisplay,
    required this.isLoading,
    required this.onTap,
  });

  final String rankDisplay;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  State<_GlowRankCard> createState() => _GlowRankCardState();
}

class _GlowRankCardState extends State<_GlowRankCard> with TickerProviderStateMixin {
  // Designation ladder (same as website "Select Designation")
  static const _ladder = <(String, double)>[
    ('Junior Consultant', 4), ('Consultant', 5), ('Senior Consultant', 6), ('Junior Sales Manager', 7),
    ('Sales Manager', 8), ('Sr. Sales Manager', 9), ('Team Sales Manager', 10), ('Sr. Team Sales Manager', 11),
    ('General Manager', 12), ('Sr. General Manager', 13), ('Vice President', 14), ('Senior Vice President', 15),
    ('Consultant President', 16), ('President', 17), ('Platinum', 18), ('Diamond', 19), ('Root', 25),
  ];
  static const _max = 25.0;

  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  late final AnimationController _fill = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..forward();
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  bool _down = false;

  @override
  void didUpdateWidget(covariant _GlowRankCard old) {
    super.didUpdateWidget(old);
    if (old.rankDisplay != widget.rankDisplay) _fill.forward(from: 0);
  }

  @override
  void dispose() {
    _pulse.dispose();
    _fill.dispose();
    _spin.dispose();
    super.dispose();
  }

  static String _fmt(double v) => '${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1)}%';

  @override
  Widget build(BuildContext context) {
    var rankName = widget.rankDisplay;
    var percentageText = '';
    final match = RegExp(r'^(.*?)\s*\((.*?)\)$').firstMatch(widget.rankDisplay);
    if (match != null) {
      rankName = (match.group(1) ?? widget.rankDisplay).trim();
      percentageText = match.group(2) ?? '';
    }
    var pct = double.tryParse(percentageText.replaceAll('%', '').trim());
    if (pct == null) {
      for (final l in _ladder) {
        if (l.$1.toLowerCase() == rankName.toLowerCase()) pct = l.$2;
      }
    }
    (String, double)? next;
    if (pct != null) {
      for (final l in _ladder) {
        if (l.$2 > pct) {
          next = l;
          break;
        }
      }
    }
    final loading = widget.isLoading;
    const gold = Color(0xFFC9A24A);

    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        duration: const Duration(milliseconds: 140),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFC9A24A), Color(0xFF8B5E10), Color(0xFF3A0A10)],
            ),
            border: Border.all(color: gold.withValues(alpha: 0.45), width: 1.2),
            boxShadow: [
              BoxShadow(color: const Color(0xFF8B5E10).withValues(alpha: 0.45), blurRadius: 16, offset: const Offset(0, 8)),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(children: [
            Positioned(right: -30, top: -30, child: _blob(110, 0.10)),
            Positioned(left: -25, bottom: -35, child: _blob(90, 0.07)),
            AnimatedBuilder(
              animation: _spin,
              builder: (_, __) => Positioned.fill(
                child: FractionalTranslation(
                  translation: Offset(-1.5 + 3 * _spin.value, 0),
                  child: Transform.rotate(
                    angle: 0.35,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [
                          Colors.white.withValues(alpha: 0),
                          Colors.white.withValues(alpha: 0.13),
                          Colors.white.withValues(alpha: 0),
                        ], stops: const [0.35, 0.5, 0.65]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_pulse, _fill, _spin]),
                        builder: (_, __) {
                          final f = Curves.easeOutCubic.transform(_fill.value);
                          final p = Curves.easeInOut.transform(_pulse.value);
                          return CustomPaint(
                            painter: _RankRingPainter(
                              progress: loading || pct == null ? 0 : (pct / _max).clamp(0, 1) * f,
                              spin: _spin.value,
                              glow: p,
                            ),
                            child: Center(
                              child: Transform.scale(
                                scale: 1 + 0.14 * p,
                                child: FittedBox(
                                  child: Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: loading
                                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: gold))
                                        : Text(
                                            pct == null ? '—' : _fmt(pct * f),
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 26,
                                              fontWeight: FontWeight.w900,
                                              shadows: [
                                                Shadow(color: gold.withValues(alpha: 0.5 + 0.5 * p), blurRadius: 8 + 10 * p),
                                                const Shadow(color: Colors.black26, offset: Offset(0, 2), blurRadius: 4),
                                              ],
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const Spacer(),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: gold.withValues(alpha: 0.5)),
                        ),
                        child: const Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.workspace_premium_rounded, size: 11, color: gold),
                          SizedBox(width: 3),
                          Text('LEVEL', style: TextStyle(color: gold, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.8)),
                        ]),
                      ),
                      const Spacer(),
                      Icon(Icons.arrow_outward_rounded, size: 18, color: Colors.white.withValues(alpha: 0.85)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 6),
                Text(
                  loading ? 'Loading…' : (rankName.isEmpty ? 'Current Level' : rankName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 2),
                Row(children: [
                  Icon(next == null ? Icons.emoji_events_rounded : Icons.trending_up_rounded, size: 12, color: gold),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      loading || pct == null
                          ? 'Active Rank & Commission'
                          : next == null
                              ? 'Top Level Achieved'
                              : 'Next ${_fmt(next.$2)} • ${next.$1}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 9.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _blob(double size, double a) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: a)),
      );
}

class _RankRingPainter extends CustomPainter {
  _RankRingPainter({required this.progress, required this.spin, required this.glow});
  final double progress;
  final double spin;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 5;
    canvas.drawCircle(c, r - 4, Paint()..color = Colors.black.withValues(alpha: 0.22));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = const Color(0xFFC9A24A).withValues(alpha: 0.18 + 0.22 * glow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 + 6 * glow),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = Colors.white.withValues(alpha: 0.18),
    );
    if (progress > 0) {
      final rect = Rect.fromCircle(center: c, radius: r);
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..shader = const SweepGradient(
            colors: [Color(0xFFF3E3B5), Color(0xFFC9A24A), Color(0xFFFFF4C2)],
          ).createShader(rect),
      );
      final a = -math.pi / 2 + 2 * math.pi * progress;
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      canvas.drawCircle(p, 3.6 + 1.4 * glow, Paint()..color = Colors.white);
    }
    final oa = 2 * math.pi * spin;
    canvas.drawCircle(c + Offset(math.cos(oa), math.sin(oa)) * (r + 1), 1.6, Paint()..color = Colors.white.withValues(alpha: 0.8));
  }

  @override
  bool shouldRepaint(covariant _RankRingPainter old) => old.progress != progress || old.spin != spin || old.glow != glow;
}


class _MonthlyTargetActivityCard extends StatefulWidget {
  const _MonthlyTargetActivityCard({
    required this.targetAmount,
    required this.achievedAmount,
    required this.recentActivities,
  });

  final double targetAmount;
  final double achievedAmount;
  final List<String> recentActivities;

  @override
  State<_MonthlyTargetActivityCard> createState() => _MonthlyTargetActivityCardState();
}

class _MonthlyTargetActivityCardState extends State<_MonthlyTargetActivityCard> with SingleTickerProviderStateMixin {
  static const _maroon = Color(0xFF6B0F1A);
  static const _deep = Color(0xFF3A0A10);
  static const _gold = Color(0xFFC9A24A);
  static const _goldLight = Color(0xFFF3E3B5);
  static const _ink = Color(0xFF2B1D1F);
  static const _slate = Color(0xFF7D6E6A);
  static const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();

  @override
  void didUpdateWidget(covariant _MonthlyTargetActivityCard old) {
    super.didUpdateWidget(old);
    if (old.achievedAmount != widget.achievedAmount || old.targetAmount != widget.targetAmount) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static String _inr(double v) {
    final s = v.round().abs().toString();
    if (s.length <= 3) return '₹$s';
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '₹${parts.join(',')},$last3';
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.targetAmount;
    final achieved = widget.achievedAmount;
    final progress = target > 0 ? (achieved / target).clamp(0.0, 1.0) : 0.0;
    final remaining = (target - achieved).clamp(0.0, double.infinity);
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final daysLeft = daysInMonth - now.day;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _gold.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(color: _maroon.withValues(alpha: 0.08), blurRadius: 24, offset: const Offset(0, 10)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeOutCubic.transform(_c.value);
          final p = progress * t;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Hero: maroon gradient with ring ──
              Container(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_maroon, _deep],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      right: -50,
                      top: -60,
                      child: Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _gold.withValues(alpha: 0.15)),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(colors: [_goldLight, _gold]),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.flag_rounded, size: 16, color: _deep),
                                ),
                                const SizedBox(width: 10),
                                const Flexible(
                                  child: Text(
                                    'Monthly Sales Target',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ]),
                              const SizedBox(height: 12),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _inr(achieved * t),
                                  style: const TextStyle(color: _goldLight, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'of ${_inr(target)} target',
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                                ),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  const Icon(Icons.calendar_month_rounded, size: 12, color: _goldLight),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${_months[now.month - 1]} • $daysLeft days left',
                                    style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
                                  ),
                                ]),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 96,
                          height: 96,
                          child: CustomPaint(
                            painter: _TargetRingPainter(p),
                            child: Center(
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                Text(
                                  '${(p * 100).toStringAsFixed(0)}%',
                                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
                                ),
                                Text(
                                  'Achieved',
                                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 0.4),
                                ),
                              ]),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── Progress bar with milestones ──
                    LayoutBuilder(builder: (context, c) {
                      final w = c.maxWidth;
                      return SizedBox(
                        height: 22,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.centerLeft,
                          children: [
                            Container(
                              height: 10,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3EDE6),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            for (final m in [0.25, 0.5, 0.75])
                              Positioned(
                                left: w * m - 1,
                                child: Container(width: 2, height: 10, color: Colors.white),
                              ),
                            Container(
                              width: (w * p).clamp(0.0, w),
                              height: 10,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [_gold, _maroon]),
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [BoxShadow(color: _gold.withValues(alpha: 0.4), blurRadius: 8)],
                              ),
                            ),
                            Positioned(
                              left: (w * p - 9).clamp(0.0, w - 18),
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: _gold, width: 3),
                                  boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.25), blurRadius: 6)],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final l in ['0%', '25%', '50%', '75%', '100%'])
                          Text(l, style: const TextStyle(fontSize: 9.5, color: _slate, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── Mini stats ──
                    Row(children: [
                      Expanded(child: _miniStat(Icons.trending_up_rounded, 'Achieved', _inr(achieved), const Color(0xFF2F7D52))),
                      const SizedBox(width: 8),
                      Expanded(child: _miniStat(Icons.hourglass_bottom_rounded, 'Remaining', _inr(remaining), _maroon)),
                      const SizedBox(width: 8),
                      Expanded(child: _miniStat(Icons.emoji_events_rounded, 'Target', _inr(target), const Color(0xFF9C7A2E))),
                    ]),
                    const SizedBox(height: 20),

                    // ── Recent Activity ──
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: _maroon.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(Icons.history_rounded, size: 16, color: _maroon),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text('Recent Activity', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _ink)),
                      ),
                      if (widget.recentActivities.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _gold.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${widget.recentActivities.length}',
                            style: const TextStyle(color: _maroon, fontSize: 11, fontWeight: FontWeight.w800),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 12),
                    if (widget.recentActivities.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAF6F0),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _gold.withValues(alpha: 0.25)),
                        ),
                        child: Column(children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(colors: [_gold.withValues(alpha: 0.25), _gold.withValues(alpha: 0.08)]),
                            ),
                            child: const Icon(Icons.inbox_rounded, color: _maroon, size: 22),
                          ),
                          const SizedBox(height: 10),
                          const Text('No recent activity yet',
                              style: TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 3),
                          const Text('Your bookings & leads will show up here',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: _slate, fontSize: 11.5, fontWeight: FontWeight.w500)),
                        ]),
                      )
                    else
                      Column(
                        children: [
                          for (var i = 0; i < widget.recentActivities.length; i++)
                            _timelineRow(widget.recentActivities[i], i == widget.recentActivities.length - 1),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _miniStat(IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: TextStyle(color: color, fontSize: 13.5, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(height: 1),
          Text(label, style: const TextStyle(color: _slate, fontSize: 10.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _timelineRow(String text, bool last) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: Column(children: [
              const SizedBox(height: 4),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: _gold, width: 3),
                ),
              ),
              if (!last)
                Expanded(child: Container(width: 2, color: _gold.withValues(alpha: 0.3))),
            ]),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 12),
              child: Text(text, style: const TextStyle(fontSize: 12.5, color: _ink, fontWeight: FontWeight.w600, height: 1.35)),
            ),
          ),
        ],
      ),
    );
  }
}

class _TargetRingPainter extends CustomPainter {
  _TargetRingPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 6;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = Colors.white.withValues(alpha: 0.12),
    );
    if (progress <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 3 * math.pi / 2,
          colors: [Color(0xFFF3E3B5), Color(0xFFC9A24A), Color(0xFFF3E3B5)],
          transform: GradientRotation(-math.pi / 2),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _TargetRingPainter old) => old.progress != progress;
}

class _AssociatePortalCard extends StatelessWidget {
  const _AssociatePortalCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.gradientColors,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String value;
  final List<Color> gradientColors;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DashboardStatCard(
      title: _titleCase(title),
      value: value,
      subtitle: subtitle,
      growth: '',
      icon: icon,
      gradientColors: gradientColors,
      accentColor: _accentFrom(gradientColors),
      onTap: onTap,
    );
  }
}

/// "TOTAL DIRECT" -> "Total Direct" (keeps TDS as-is)
String _titleCase(String s) => s
    .split(' ')
    .map((w) => w.isEmpty || w == 'TDS' ? w : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
    .join(' ');

/// Lighter tint of the first gradient color, used for the accent dot.
Color _accentFrom(List<Color> colors) =>
    Color.lerp(colors.isNotEmpty ? colors.first : const Color(0xFF6B0F1A), Colors.white, 0.55)!;

// ════════════════════════════════════════════════════════════════════
//  DASHBOARD BRAND FOOTER (Logo) – same as Admin dashboard
// ════════════════════════════════════════════════════════════════════

class _DashboardBrandFooter extends StatelessWidget {
  const _DashboardBrandFooter({required this.portalName});

  final String portalName;

  static const _maroon = Color(0xFF6B0F1A);
  static const _gold = Color(0xFFC9A24A);
  static const _slate = Color(0xFFB8ABA5);

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 20), child: child),
      ),
      child: Column(
        children: [
          Row(children: [
            Expanded(
              child: Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [_gold.withValues(alpha: 0), _gold.withValues(alpha: 0.6)]),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Icon(Icons.wb_sunny_rounded, size: 16, color: _gold),
            ),
            Expanded(
              child: Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [_gold.withValues(alpha: 0.6), _gold.withValues(alpha: 0)]),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 26),
          Image.asset(
            AppAssets.logo,
            height: 120,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.home_work_rounded, size: 70, color: _maroon),
          ),
          const SizedBox(height: 14),
          const Text(
            'Building Trust • Creating Homes',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: _maroon,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '© ${DateTime.now().year} Ādi Shakti Coloniser & Homebuilders Pvt. Ltd.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10.5, color: _slate, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 3),
          Text(
            '$portalName • v1.0.0',
            style: const TextStyle(fontSize: 10, color: _slate, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  PREMIUM TOP BAR (logo, name, notification bell, profile avatar)
// ════════════════════════════════════════════════════════════════════

class _PremiumTopBar extends StatelessWidget implements PreferredSizeWidget {
  const _PremiumTopBar({
    required this.portalLabel,
    this.pageTitle,
    required this.fallbackInitials,
    required this.onBellTap,
    required this.onAvatarTap,
    this.notificationCount = 3,
  });

  final String portalLabel;
  final String? pageTitle;
  final String fallbackInitials;
  final VoidCallback onBellTap;
  final VoidCallback onAvatarTap;
  final int notificationCount;

  static const _maroon = Color(0xFF6B0F1A);
  static const _deepMaroon = Color(0xFF3A0A10);
  static const _gold = Color(0xFFC9A24A);
  static const _cream = Color(0xFFFAF6F0);

  @override
  Size get preferredSize => const Size.fromHeight(72);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: _maroon.withValues(alpha: 0.06), blurRadius: 14, offset: const Offset(0, 4)),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 72,
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _squareButton(
                        icon: Icons.menu_rounded,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          Scaffold.of(context).openDrawer();
                        },
                      ),
                      const SizedBox(width: 10),
                      Image.asset(
                        AppAssets.logo,
                        height: 42,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(Icons.home_work_rounded, color: _maroon, size: 30),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: _GreetingTitle(portalLabel: portalLabel, pageTitle: pageTitle)),
                      const SizedBox(width: 8),
                      _PulseBell(count: notificationCount, onTap: onBellTap),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onAvatarTap();
                        },
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2.2),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: SweepGradient(colors: [_gold, _maroon, _gold, Color(0xFFF3E3B5), _gold]),
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                child: CircleAvatar(
                                  radius: 17,
                                  backgroundColor: _deepMaroon,
                                  child: FutureBuilder<List<String?>>(
                                    future: Future.wait([SessionStorage.getUserName(), SessionStorage.getUserId()]),
                                    builder: (context, snapshot) {
                                      final name = (snapshot.data?[0] ?? '').trim();
                                      final id = (snapshot.data?[1] ?? '').trim();
                                      final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
                                      final text = parts.isNotEmpty
                                          ? parts.take(2).map((p) => p[0].toUpperCase()).join()
                                          : (id.isNotEmpty ? id.substring(0, id.length >= 2 ? 2 : 1).toUpperCase() : fallbackInitials);
                                      return Text(text, style: const TextStyle(color: Color(0xFFF3E3B5), fontWeight: FontWeight.w900, fontSize: 12));
                                    },
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 1,
                              bottom: 1,
                              child: Container(
                                width: 11,
                                height: 11,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2F7D52),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 1.2,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      _gold.withValues(alpha: 0),
                      _gold.withValues(alpha: 0.55),
                      _gold.withValues(alpha: 0),
                    ]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _squareButton({required IconData icon, required VoidCallback onTap}) => Material(
        color: _cream,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _gold.withValues(alpha: 0.25)),
            ),
            child: Icon(icon, color: _maroon, size: 24),
          ),
        ),
      );
}

/// Bell button with count badge and a soft pulsing ring.
class _PulseBell extends StatefulWidget {
  const _PulseBell({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;

  @override
  State<_PulseBell> createState() => _PulseBellState();
}

class _PulseBellState extends State<_PulseBell> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const maroon = Color(0xFF6B0F1A);
    const gold = Color(0xFFC9A24A);
    return Material(
      color: const Color(0xFFFAF6F0),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: gold.withValues(alpha: 0.25)),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              const Icon(Icons.notifications_rounded, color: maroon, size: 23),
              if (widget.count > 0)
                Positioned(
                  right: -5,
                  top: -5,
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (_, child) {
                      final t = _c.value;
                      return Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 16 + 12 * t,
                            height: 16 + 12 * t,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFB4232C).withValues(alpha: 0.35 * (1 - t)),
                            ),
                          ),
                          child!,
                        ],
                      );
                    },
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 16),
                      height: 16,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFB4232C),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(
                        widget.count > 9 ? '9+' : '${widget.count}',
                        style: const TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w900, height: 1),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Header text next to the logo (same on Admin / Associate / Customer).
/// Title shown next to the logo on sub-tabs, or empty on Dashboard.
class _GreetingTitle extends StatelessWidget {
  const _GreetingTitle({this.portalLabel, this.pageTitle});
  final String? portalLabel;
  final String? pageTitle;

  static const _gGold = Color(0xFFC9A24A);
  static const _gGoldDark = Color(0xFF9C7A2E);

  @override
  Widget build(BuildContext context) {
    final title = (pageTitle ?? '').trim();
    if (title.isEmpty) return const SizedBox.shrink();

    final icon = _pageIcon(title);

    // FittedBox = full text always visible; shrinks a little only on small phones
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: _gGoldDark),
        const SizedBox(width: 5),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (r) => const LinearGradient(colors: [_gGoldDark, _gGold]).createShader(r),
          child: Text(
            title,
            maxLines: 1,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 0.1),
          ),
        ),
      ]),
    );
  }

  static IconData _pageIcon(String t) {
    final s = t.toLowerCase();
    if (s.contains('propert')) return Icons.home_work_rounded;
    if (s.contains('associate')) return Icons.groups_rounded;
    if (s.contains('client') || s.contains('customer')) return Icons.people_alt_rounded;
    if (s.contains('booking')) return Icons.calendar_month_rounded;
    if (s.contains('profile')) return Icons.person_rounded;
    return Icons.dashboard_rounded;
  }
}
