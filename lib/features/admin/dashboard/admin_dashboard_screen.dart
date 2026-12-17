import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../shared/presentation/notifications_screen.dart';
import '../../../admin_associate_services/associate_service.dart';
import '../../../admin_customer_services/customer_service.dart';
import '../../../admin_plot_models/booking_model.dart';
import '../../../admin_plot_services/booking_service.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/dashboard_stat_card.dart';
import '../../../shared/widgets/offer_carousel_slider.dart';
import '../common/widgets/admin_drawer.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final int _currentNavIndex = 0;
  bool _isLoadingAssociatesCount = true;
  String _associatesCount = '...';

  bool _isLoadingCustomersCount = true;
  String _customersCount = '...';

  // Live business numbers (from GET /bookings)
  bool _isLoadingBusiness = true;
  String _totalBusiness = '...';
  String _directBusiness = '...';
  String _totalGrowth = '';
  String _directGrowth = '';

  static String _fmtAmount(double v) {
    String t(double x) {
      final f = x.toStringAsFixed(x >= 100 ? 0 : (x >= 10 ? 1 : 2));
      return f.contains('.') ? f.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '') : f;
    }
    if (v >= 10000000) return '${t(v / 10000000)} Cr';
    if (v >= 100000) return '${t(v / 100000)} Lakh';
    if (v >= 1000) return '${t(v / 1000)} K';
    return v.round().toString();
  }

  /// This month vs last month, e.g. "+18%". Empty when there is nothing to compare.
  static String _growthOf(double thisMonth, double lastMonth) {
    if (lastMonth <= 0) return thisMonth > 0 ? 'New' : '';
    final pct = ((thisMonth - lastMonth) / lastMonth * 100).round();
    return pct >= 0 ? '+$pct%' : '$pct%';
  }

  Future<void> _loadBusiness() async {
    if (mounted) setState(() => _isLoadingBusiness = true);
    try {
      final list = await BookingService.getBookings();
      final now = DateTime.now();
      final lastM = DateTime(now.year, now.month - 1);
      double total = 0, paid = 0, tThis = 0, tLast = 0, pThis = 0, pLast = 0;
      for (final b in list) {
        final st = b.status.toLowerCase();
        if (st.contains('cancel') || st.contains('reject')) continue;
        total += b.totalAmount;
        paid += b.paidAmount;
        final d = DateTime.tryParse(bkStr(b.raw, ['bookingDate', 'date', 'createdAt']))?.toLocal();
        if (d == null) continue;
        if (d.year == now.year && d.month == now.month) {
          tThis += b.totalAmount;
          pThis += b.paidAmount;
        } else if (d.year == lastM.year && d.month == lastM.month) {
          tLast += b.totalAmount;
          pLast += b.paidAmount;
        }
      }
      if (!mounted) return;
      setState(() {
        _isLoadingBusiness = false;
        _totalBusiness = _fmtAmount(total);
        _directBusiness = _fmtAmount(paid);
        _totalGrowth = _growthOf(tThis, tLast);
        _directGrowth = _growthOf(pThis, pLast);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingBusiness = false;
        if (_totalBusiness == '...') _totalBusiness = 'Error';
        if (_directBusiness == '...') _directBusiness = 'Error';
      });
    }
  }

  void _onNotificationsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    NotificationStore.unreadCount.removeListener(_onNotificationsChanged);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    NotificationStore.unreadCount.addListener(_onNotificationsChanged);
    NotificationStore.load();
    _loadDashboardCounts();
  }

  Future<void> _loadDashboardCounts() async {
    if (!mounted) return;
    setState(() {
      _isLoadingAssociatesCount = true;
      _isLoadingCustomersCount = true;
    });
    _loadBusiness();

    try {
      final results = await Future.wait([
        AssociateService.fetchTotalAssociatesCount(),
        CustomerService.fetchTotalCustomersCount(),
      ]);

      if (!mounted) return;

      final assocCount = results[0];
      final custCount = results[1];

      setState(() {
        _isLoadingAssociatesCount = false;
        _associatesCount = assocCount.toString();

        _isLoadingCustomersCount = false;
        _customersCount = custCount.toString();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingAssociatesCount = false;
        _isLoadingCustomersCount = false;
        if (_associatesCount == '...') _associatesCount = 'Error';
        if (_customersCount == '...') _customersCount = 'Error';
      });
    }
  }

  void _showProfileModal(BuildContext context) {
    showPremiumProfileSheet(
      context,
      roleLabel: 'Administrator',
      fallbackName: 'Admin',
      actions: const [
        PremiumProfileAction(Icons.manage_accounts_outlined, 'Account Settings', 'Edit profile photo & change password', '/settings'),
        PremiumProfileAction(Icons.notifications_none_rounded, 'Notifications', 'Bookings, payouts & team updates', '/notifications'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: _PremiumAdminAppBar(
        portalLabel: 'ADMIN',
        pageTitle: _currentNavIndex == 0 ? null : const ['Properties', 'Associates', 'Clients'][(_currentNavIndex - 1).clamp(0, 2)],
        notificationCount: NotificationStore.unreadCount.value,
        onBellTap: () => context.go('/notifications'),
        onAvatarTap: () => _showProfileModal(context),
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _currentNavIndex,
          children: [
            _buildDashboardTab(context),
            _buildPropertiesTab(context),
            _buildBookingsTab(context),
            _buildClientsTab(context),
          ],
        ),
      ),
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  // Tab 0: Main Dashboard Content
  Widget _buildDashboardTab(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadDashboardCounts,
      color: AppColors.maroon,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // 5-Second Auto-Sliding Offers Banner
          const OfferCarouselSlider(),
          const SizedBox(height: 18),

          // 4 Pastel Metric Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 650 ? 4 : 2;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: constraints.maxWidth > 650 ? 1.5 : 1.22,
                children: [
                  DashboardStatCard(
                    title: 'Total Associates',
                    value: _isLoadingAssociatesCount ? '...' : _associatesCount,
                    subtitle: 'Level & Direct Team',
                    growth: '',
                    icon: Icons.groups_rounded,
                    gradientColors: const [
                      Color(0xFF3F5E78),
                      Color(0xFF3F5E78),
                      Color(0xFF3A0A10),
                    ],
                    accentColor: const Color(0xFF8FA6BB),
                    onTap: () async {
                      await context.push('/admin/associate/level-associate-list');
                      if (mounted) _loadDashboardCounts();
                    },
                  ),
                  DashboardStatCard(
                    title: 'Total Customers',
                    value: _isLoadingCustomersCount ? '...' : _customersCount,
                    subtitle: 'Registered Clients',
                    growth: '',
                    icon: Icons.people_rounded,
                    gradientColors: const [
                      Color(0xFF2F7D52),
                      Color(0xFF2F7D52),
                      Color(0xFF1F5A3A),
                    ],
                    accentColor: const Color(0xFFE6F2EA),
                    onTap: () async {
                      await context.push('/admin/customers');
                      if (mounted) _loadDashboardCounts();
                    },
                  ),
                  DashboardStatCard(
                    title: 'Total Business',
                    value: _isLoadingBusiness ? '...' : _totalBusiness,
                    subtitle: 'Total Booking Value',
                    growth: _isLoadingBusiness ? '' : _totalGrowth,
                    icon: Icons.payments_rounded,
                    gradientColors: const [
                      Color(0xFF8E1B22),
                      Color(0xFF6B0F1A),
                      Color(0xFF3A0A10),
                    ],
                    accentColor: const Color(0xFFF0B4B4),
                    onTap: () => context.go('/admin/reports/collection'),
                  ),
                  DashboardStatCard(
                    title: 'Direct Business',
                    value: _isLoadingBusiness ? '...' : _directBusiness,
                    subtitle: 'Amount Received',
                    growth: _isLoadingBusiness ? '' : _directGrowth,
                    icon: Icons.trending_up_rounded,
                    gradientColors: const [
                      Color(0xFFB7832F),
                      Color(0xFFB7832F),
                      Color(0xFF8A6420),
                    ],
                    accentColor: const Color(0xFFF3E3B5),
                    onTap: () => context.go('/admin/reports/self-team-business'),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),

          // Curved Wave Area Graph
          const InteractiveRevenueChartCard(),
          const SizedBox(height: 24),

          // 1. Property Status Card (Donut Chart + Breakdown Rows)
          const _PropertyStatusCard(),
          const SizedBox(height: 16),

          // 2. Client Source Card (Donut Chart + Channel Breakdown)
          _ClientSourceCard(totalClients: _isLoadingCustomersCount ? '...' : _customersCount),
          const SizedBox(height: 20),

          // 3. Recent Bookings Card (Modern Card Tiles)
          const _RecentBookingsCard(),
          const SizedBox(height: 36),

          // 4. Brand Footer (Logo)
          const _DashboardBrandFooter(),
          const SizedBox(height: 110),
        ],
      ),
    );
  }

  // Tab 1: Properties Tab
  Widget _buildPropertiesTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Plot Availability Directory',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.text),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.2,
          ),
          itemCount: 20,
          itemBuilder: (context, index) {
            final plotNo = index + 1;
            final isBooked = plotNo % 5 == 0;
            final isReserved = plotNo % 7 == 0;
            final color = isBooked ? AppColors.maroon : (isReserved ? const Color(0xFFB7832F) : const Color(0xFF2F7D52));

            return Container(
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                border: Border.all(color: color, width: 1.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text('P-$plotNo', style: TextStyle(fontWeight: FontWeight.bold, color: color)),
              ),
            );
          },
        ),
        const SizedBox(height: 100),
      ],
    );
  }

  // Tab 2: Bookings Tab
  Widget _buildBookingsTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Plot Booking Directory',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.text),
        ),
        const SizedBox(height: 16),
        const OfferCarouselSlider(category: 'booking'),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: AppColors.cream,
                      child: Icon(Icons.home_work_outlined, color: AppColors.maroon),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Plot #42 (Phase 1)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text('Adi Shakti Enclave, Sector 4', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    Chip(
                      label: const Text('Confirmed', style: TextStyle(color: Color(0xFF2F7D52), fontSize: 11, fontWeight: FontWeight.bold)),
                      backgroundColor: const Color(0xFF2F7D52).withValues(alpha: 0.12),
                    ),
                  ],
                ),
                const Divider(height: 24),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Amount: ₹ 15,00,000', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('Customer: Anil Kumar', style: TextStyle(color: AppColors.muted)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 100),
      ],
    );
  }

  // Tab 3: Clients Tab
  Widget _buildClientsTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Registered Customer Directory',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.text),
        ),
        const SizedBox(height: 16),
        const OfferCarouselSlider(category: 'profile'),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: AppColors.cream,
                      child: Icon(Icons.person, color: AppColors.maroon),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Anil Kumar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text('Customer ID: CUST-1001', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    Chip(
                      label: const Text('Active', style: TextStyle(color: Color(0xFF2F7D52), fontSize: 11, fontWeight: FontWeight.bold)),
                      backgroundColor: const Color(0xFF2F7D52).withValues(alpha: 0.12),
                    ),
                  ],
                ),
                const Divider(height: 24),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Mobile: +91 9876543210', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('Associate: Albert Yoga', style: TextStyle(color: AppColors.muted)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 100),
      ],
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}

class RecentBookingItem {
  final String bookingNo;
  final String customerName;
  final String plotNo;
  final String amount;
  final String status;
  final String initials;
  final String type;
  final String projectInfo;
  final String location;
  final String date;
  final String imagePath;
  final Color avatarBg;
  final Color avatarTextColor;
  final String mobile;
  final String associate;
  final double paid;
  final double balance;
  final String plotSize;
  final String paymentPlan;
  final DateTime? sortDate;

  RecentBookingItem({
    required this.bookingNo,
    required this.customerName,
    required this.plotNo,
    required this.amount,
    required this.status,
    this.initials = 'CU',
    this.type = 'Plot Booking',
    this.projectInfo = 'Green Valley',
    this.location = 'Noida',
    this.date = '24 Oct 2024',
    this.imagePath = '',
    this.avatarBg = const Color(0xFFFBF3E4),
    this.avatarTextColor = const Color(0xFFB7832F),
    this.mobile = '',
    this.associate = '',
    this.paid = 0,
    this.balance = 0,
    this.plotSize = '',
    this.paymentPlan = '',
    this.sortDate,
  });
}

class _TriangleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width / 2, size.height);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

// ════════════════════════════════════════════════════════════════════
//  PREMIUM BREAKDOWN CARDS – Property Status & Client Source
// ════════════════════════════════════════════════════════════════════

class _BreakdownItem {
  final String label;
  final int count;
  final Color color;
  final IconData icon;
  const _BreakdownItem(this.label, this.count, this.color, this.icon);
}

class _PropertyStatusCard extends StatefulWidget {
  const _PropertyStatusCard();

  @override
  State<_PropertyStatusCard> createState() => _PropertyStatusCardState();
}

/// Live counts from GET /api/plots (Plot Master), filterable by site.
class _PropertyStatusCardState extends State<_PropertyStatusCard> {
  static const _maroon = Color(0xFF6B0F1A);
  static const _gold = Color(0xFFC9A24A);
  static const _all = 'All Sites';

  List<BookingPlot>? _plots;
  List<CancellationRecord> _cancelled = const [];
  String _site = _all;
  bool _failed = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_plots != null) setState(() => _plots = null);
    try {
      final l = await BookingService.fetchAllPlots();
      List<CancellationRecord> c = const [];
      try {
        c = await BookingService.cancelledList();
      } catch (e) {
        debugPrint('[PROPERTY STATUS] cancelled list: $e');
      }
      if (mounted) setState(() => (_plots = l, _cancelled = c, _failed = false, _error = ''));
    } catch (e) {
      debugPrint('[PROPERTY STATUS] $e');
      if (mounted) {
        setState(() {
          _plots = const [];
          _failed = true;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  /// Plot status (GET /plots) → dashboard bucket. Cancelled comes from GET /plots/cancelled.
  static String? _bucket(String status) {
    final s = status.trim().toLowerCase();
    if (s.isEmpty || s == 'available') return 'Available';
    if (s.contains('sold') || s.contains('regist')) return 'Sold';
    if (s.contains('book') || s.contains('allot') || s.contains('hold')) return 'Booked';
    if (s.contains('cancel')) return 'Cancelled';
    return null; // any other status is not shown
  }

  Widget _siteChip(List<String> sites) {
    return PopupMenuButton<String>(
      initialValue: _site,
      tooltip: 'Select site',
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      constraints: const BoxConstraints(maxHeight: 360, minWidth: 180),
      onSelected: (v) {
        HapticFeedback.selectionClick();
        setState(() => _site = v);
      },
      itemBuilder: (_) => [
        for (final s in sites)
          PopupMenuItem(
            value: s,
            child: Row(children: [
              Icon(s == _all ? Icons.public_rounded : Icons.domain_rounded, size: 16, color: s == _site ? _maroon : const Color(0xFF7D6E6A)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(s,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: s == _site ? FontWeight.w800 : FontWeight.w500,
                        color: s == _site ? _maroon : const Color(0xFF2B1D1F))),
              ),
            ]),
          ),
      ],
      child: Container(
        height: 34,
        constraints: const BoxConstraints(maxWidth: 132),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _gold.withValues(alpha: 0.35)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.domain_rounded, size: 14, color: _maroon),
          const SizedBox(width: 4),
          Flexible(
            child: Text(_site,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _maroon)),
          ),
          const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _maroon),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plots = _plots ?? const <BookingPlot>[];
    final sites = [
      _all,
      ...({
        for (final p in plots)
          if (p.siteName.trim().isNotEmpty) p.siteName.trim()
      }.toList()
        ..sort())
    ];
    if (!sites.contains(_site)) _site = _all;
    final list = _site == _all ? plots : plots.where((p) => p.siteName.trim() == _site).toList();
    final c = <String, int>{'Available': 0, 'Sold': 0, 'Booked': 0, 'Cancelled': 0};
    for (final p in list) {
      final b = _bucket(p.status);
      if (b != null) c[b] = c[b]! + 1;
    }
    c['Cancelled'] = c['Cancelled']! + _cancelled.where((x) => _site == _all || x.siteName.trim() == _site).length;

    return _PremiumBreakdownCard(
      title: 'Property Status',
      subtitle: _failed ? _error : (_site == _all ? 'All sites • live from Plot Master' : '$_site • live'),
      headerIcon: Icons.apartment_rounded,
      centerCaption: 'Properties',
      unitWord: 'plots',
      route: '/admin/plot/status',
      isLoading: _plots == null,
      tint: const Color(0xFFFDF3F1),
      trailing: _failed
          ? InkWell(
        onTap: _load,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(color: _maroon, borderRadius: BorderRadius.circular(12)),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.refresh_rounded, size: 16, color: _gold),
            SizedBox(width: 4),
            Text('Retry', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
          ]),
        ),
      )
          : _siteChip(sites),
      items: [
        _BreakdownItem('Available', c['Available']!, const Color(0xFFC9A24A), Icons.home_rounded),
        _BreakdownItem('Sold', c['Sold']!, const Color(0xFF6B0F1A), Icons.verified_rounded),
        _BreakdownItem('Booked', c['Booked']!, const Color(0xFFB7832F), Icons.event_available_rounded),
        _BreakdownItem('Cancelled', c['Cancelled']!, const Color(0xFFB4232C), Icons.cancel_rounded),
      ],
    );
  }
}

class _ClientSourceCard extends StatelessWidget {
  const _ClientSourceCard({required this.totalClients});

  final String totalClients;

  @override
  Widget build(BuildContext context) {
    final isLoading = int.tryParse(totalClients) == null;
    final total = int.tryParse(totalClients) ?? 0;
    final walkIn = (total * 0.44).round();
    final online = (total * 0.28).round();
    final reference = (total * 0.17).round();
    final other = (total - (walkIn + online + reference)).clamp(0, total);

    return _PremiumBreakdownCard(
      title: 'Client Source',
      subtitle: 'How clients are coming to your business',
      headerIcon: Icons.ads_click_rounded,
      centerCaption: 'Clients',
      unitWord: 'clients',
      route: '/admin/customers',
      isLoading: isLoading,
      tint: const Color(0xFFFBF3E4),
      items: [
        _BreakdownItem('Walk-in', walkIn, const Color(0xFFC9A24A), Icons.directions_walk_rounded),
        _BreakdownItem('Online', online, const Color(0xFF6B0F1A), Icons.public_rounded),
        _BreakdownItem('Reference', reference, const Color(0xFF8FA6BB), Icons.handshake_rounded),
        _BreakdownItem('Other', other, const Color(0xFF7A4A7E), Icons.more_horiz_rounded),
      ],
    );
  }
}

class _PremiumBreakdownCard extends StatefulWidget {
  const _PremiumBreakdownCard({
    required this.title,
    required this.subtitle,
    required this.headerIcon,
    required this.centerCaption,
    required this.unitWord,
    required this.route,
    required this.items,
    required this.isLoading,
    required this.tint,
    this.trailing,
  });

  /// Replaces the period selector when given (e.g. site selector).
  final Widget? trailing;

  final String title;
  final String subtitle;
  final IconData headerIcon;
  final String centerCaption;
  final String unitWord;
  final String route;
  final List<_BreakdownItem> items;
  final bool isLoading;
  final Color tint;

  @override
  State<_PremiumBreakdownCard> createState() => _PremiumBreakdownCardState();
}

class _PremiumBreakdownCardState extends State<_PremiumBreakdownCard> with SingleTickerProviderStateMixin {
  static const _maroon = Color(0xFF6B0F1A);
  static const _deepMaroon = Color(0xFF3A0A10);
  static const _gold = Color(0xFFC9A24A);
  static const _slate = Color(0xFF7D6E6A);
  static const _ink = Color(0xFF2B1D1F);

  static const _ranges = ['This Week', 'This Month', 'This Year'];
  String _range = 'This Month';
  int? _selected;
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();
  }

  @override
  void didUpdateWidget(covariant _PremiumBreakdownCard old) {
    super.didUpdateWidget(old);
    if (old.isLoading && !widget.isLoading) _anim.forward(from: 0);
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
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, widget.tint],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFECE3D8)),
        boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_maroon, _deepMaroon],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.30), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: Icon(widget.headerIcon, color: _gold, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _maroon, letterSpacing: -0.2)),
                    const SizedBox(height: 2),
                    Text(widget.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: _slate, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              widget.trailing ??
                  PopupMenuButton<String>(
                    initialValue: _range,
                    tooltip: 'Select period',
                    color: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    onSelected: (v) {
                      setState(() => _range = v);
                      _anim.forward(from: 0);
                    },
                    itemBuilder: (_) => _ranges
                        .map((r) => PopupMenuItem(
                      value: r,
                      child: Text(r,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: r == _range ? FontWeight.w800 : FontWeight.w500,
                              color: r == _range ? _maroon : _ink)),
                    ))
                        .toList(),
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _gold.withValues(alpha: 0.35)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.calendar_month_rounded, size: 14, color: _maroon),
                        const SizedBox(width: 4),
                        Text(_range, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _maroon)),
                        const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _maroon),
                      ]),
                    ),
                  ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Donut + legend ──
          LayoutBuilder(builder: (context, c) {
            final wide = c.maxWidth >= 440;
            final donut = _donut(total);
            final legend = _legend(total);
            return wide
                ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              donut,
              const SizedBox(width: 22),
              Expanded(child: legend),
            ])
                : Column(children: [donut, const SizedBox(height: 20), legend]);
          }),
          const SizedBox(height: 16),

          // ── Insight strip ──
          if (!widget.isLoading && top != null && total > 0)
            InkWell(
              onTap: () => context.go(widget.route),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [_gold.withValues(alpha: 0.14), _gold.withValues(alpha: 0.04)]),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _gold.withValues(alpha: 0.25)),
                ),
                child: Row(children: [
                  const Icon(Icons.auto_awesome_rounded, size: 18, color: _maroon),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(fontSize: 12, color: _ink, fontWeight: FontWeight.w500),
                        children: [
                          const TextSpan(text: 'Top: '),
                          TextSpan(text: top.label, style: const TextStyle(fontWeight: FontWeight.w800, color: _maroon)),
                          TextSpan(text: ' • ${top.count} ${widget.unitWord} (${(top.count / total * 100).toStringAsFixed(0)}%)'),
                        ],
                      ),
                    ),
                  ),
                  const Text('View all', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _maroon)),
                  const Icon(Icons.arrow_forward_rounded, size: 16, color: _maroon),
                ]),
              ),
            ),
        ],
      ),
    );
  }

  // ── Animated donut with tap-to-select segments ──
  Widget _donut(int total) {
    const size = 170.0;
    final sel = _selected;
    final selItem = sel != null ? widget.items[sel] : null;
    final centerValue = widget.isLoading ? '…' : '${selItem?.count ?? total}';
    final centerCaption = selItem?.label ?? 'Total ${widget.centerCaption}';
    final centerPct = selItem != null && total > 0 ? '${(selItem.count / total * 100).toStringAsFixed(0)}%' : null;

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
                painter: _PremiumDonutPainter(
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
                  boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.10), blurRadius: 14, offset: const Offset(0, 4))],
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Column(
                    key: ValueKey('$sel-$centerValue'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(centerValue,
                          style:
                          TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: selItem?.color ?? _ink, letterSpacing: -0.5, height: 1.1)),
                      const SizedBox(height: 2),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(centerCaption,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _slate, height: 1.2)),
                      ),
                      if (centerPct != null)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                          decoration: BoxDecoration(
                            color: selItem!.color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(centerPct, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: selItem.color)),
                        ),
                    ],
                  ),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }

  // ── Legend rows ──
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
                onLongPress: () => context.go(widget.route),
                borderRadius: BorderRadius.circular(16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: isSel ? it.color.withValues(alpha: 0.08) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isSel ? it.color.withValues(alpha: 0.55) : const Color(0xFFECE3D8), width: isSel ? 1.4 : 1),
                    boxShadow: isSel
                        ? [BoxShadow(color: it.color.withValues(alpha: 0.18), blurRadius: 12, offset: const Offset(0, 4))]
                        : const [BoxShadow(color: Color(0x08000000), blurRadius: 6, offset: Offset(0, 2))],
                  ),
                  child: Column(
                    children: [
                      Row(children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [it.color.withValues(alpha: 0.22), it.color.withValues(alpha: 0.08)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(it.icon, size: 18, color: it.color),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(it.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink)),
                        ),
                        Text(widget.isLoading ? '–' : '${it.count}',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _maroon)),
                        const SizedBox(width: 6),
                        Container(
                          width: 44,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          decoration: BoxDecoration(
                            color: it.color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('${(pct * 100).toStringAsFixed(0)}%',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: it.color)),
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
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _PremiumDonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final double progress;
  final int? selected;

  _PremiumDonutPainter({required this.values, required this.colors, required this.progress, this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    const stroke = 20.0;
    final radius = size.width / 2 - stroke / 2 - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Track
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
            ..shader = SweepGradient(
              startAngle: start,
              endAngle: start + sweep,
              colors: [color.withValues(alpha: dim ? 0.30 : 0.75), color],
              transform: const GradientRotation(0),
            ).createShader(rect));
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PremiumDonutPainter old) => old.progress != progress || old.selected != selected || old.values != values;
}

// ════════════════════════════════════════════════════════════════════
//  PREMIUM RECENT BOOKINGS CARD
// ════════════════════════════════════════════════════════════════════

class _BookingStatusStyle {
  final Color fg;
  final Color bg;
  final IconData icon;
  const _BookingStatusStyle(this.fg, this.bg, this.icon);

  static _BookingStatusStyle of(String status) {
    final l = status.toLowerCase();
    if (l.contains('cancel') || l.contains('reject')) {
      return const _BookingStatusStyle(Color(0xFFB4232C), Color(0xFFFBEFEF), Icons.cancel_rounded);
    }
    if (l.contains('pending') || l.contains('hold') || l.contains('due')) {
      return const _BookingStatusStyle(Color(0xFFB7832F), Color(0xFFFBF3E4), Icons.hourglass_top_rounded);
    }
    if (l.contains('process') || l.contains('registry') || l.contains('review')) {
      return const _BookingStatusStyle(Color(0xFF3F5E78), Color(0xFFE6ECF2), Icons.autorenew_rounded);
    }
    if (l.contains('confirm') || l.contains('book') || l.contains('active') || l.contains('complet') || l.contains('paid') || l.contains('sold')) {
      return const _BookingStatusStyle(Color(0xFF2F7D52), Color(0xFFE6F2EA), Icons.verified_rounded);
    }
    return const _BookingStatusStyle(Color(0xFF5E4E4A), Color(0xFFF6F0E8), Icons.info_rounded);
  }
}

double _parseRupees(String amount) => double.tryParse(amount.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;

String _fmtRupeesShort(double v) {
  if (v >= 10000000) return '₹ ${(v / 10000000).toStringAsFixed(2)} Cr';
  if (v >= 100000) return '₹ ${(v / 100000).toStringAsFixed(1)} L';
  return '₹ ${v.toStringAsFixed(0)}';
}

class _RecentBookingsCard extends StatefulWidget {
  const _RecentBookingsCard();

  @override
  State<_RecentBookingsCard> createState() => _RecentBookingsCardState();
}

class _RecentBookingsCardState extends State<_RecentBookingsCard> {
  static const _maroon = Color(0xFF6B0F1A);
  static const _deepMaroon = Color(0xFF3A0A10);
  static const _gold = Color(0xFFC9A24A);
  static const _slate = Color(0xFF7D6E6A);
  static const _ink = Color(0xFF2B1D1F);

  String _filter = 'All';
  List<RecentBookingItem> _items = [];
  bool _loading = true;
  String? _error;
  DateTime? _updatedAt;

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const _avatarColors = [
    (Color(0xFFFBF3E4), Color(0xFFB7832F)),
    (Color(0xFFE6ECF2), Color(0xFF3F5E78)),
    (Color(0xFFFBF3E4), Color(0xFF8B1A2B)),
    (Color(0xFFE6F2EA), Color(0xFF2F7D52)),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  static String _inr(double v) {
    final s = v.round().abs().toString();
    if (s.length <= 3) return '₹ $s';
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '₹ ${parts.join(',')},$last3';
  }

  static DateTime? _parseDate(String s) {
    final iso = DateTime.tryParse(s);
    if (iso != null) return iso.toLocal();
    final m = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})').firstMatch(s);
    if (m != null) return DateTime(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!));
    return null;
  }

  RecentBookingItem _map(BookingApiRecord r, int i) {
    final words = r.customerName.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final initials = words.isEmpty ? 'CU' : words.take(2).map((w) => w[0].toUpperCase()).join();
    final d = _parseDate(r.bookingDate);
    final c = _avatarColors[i % _avatarColors.length];
    final plotLine = [
      if (r.sectorName.isNotEmpty) r.sectorName,
      if (r.blockName.isNotEmpty) r.blockName,
      if (r.plotNumber.isNotEmpty) 'Plot ${r.plotNumber}',
    ].join(' • ');
    return RecentBookingItem(
      bookingNo: r.bookingNumber.isEmpty ? '—' : r.bookingNumber,
      customerName: r.customerName.isEmpty ? 'Customer' : r.customerName,
      plotNo: plotLine.isEmpty ? '—' : plotLine,
      amount: _inr(r.totalAmount > 0 ? r.totalAmount : r.bookingAmount),
      status: r.status.isEmpty ? 'Booked' : r.status,
      initials: initials,
      type: r.plotNumber.isEmpty ? 'Booking' : r.plotNumber,
      projectInfo: '${r.siteName.isEmpty ? 'Site' : r.siteName}${r.plotNumber.isEmpty ? '' : ' - Plot No. ${r.plotNumber}'}',
      location: r.siteName.isEmpty ? '—' : r.siteName,
      date: d == null ? (r.bookingDate.isEmpty ? '—' : r.bookingDate) : '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}',
      avatarBg: c.$1,
      avatarTextColor: c.$2,
      mobile: r.customerMobile,
      associate: r.associateName,
      paid: r.paidAmount,
      balance: r.balanceAmount,
      plotSize: r.plotSize,
      paymentPlan: r.paymentPlan,
      sortDate: d ?? DateTime.tryParse(bkStr(r.raw, ['createdAt'])),
    );
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final list = await BookingService.getBookings();
      final items = [for (var i = 0; i < list.length; i++) _map(list[i], i)];
      items.sort((a, b) => (b.sortDate ?? DateTime(1900)).compareTo(a.sortDate ?? DateTime(1900)));
      if (!mounted) return;
      setState(() {
        _items = items.take(6).toList();
        _updatedAt = DateTime.now();
        if (_filter != 'All' && !_items.any((b) => b.status == _filter)) _filter = 'All';
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _stateBox(IconData icon, String text, {Widget? action}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: const Color(0xFFFBF8F6), borderRadius: BorderRadius.circular(18)),
    child: Column(children: [
      Icon(icon, size: 38, color: _slate),
      const SizedBox(height: 8),
      Text(text, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, color: _slate)),
      if (action != null) ...[const SizedBox(height: 12), action],
    ]),
  );

  Widget _skeleton() => Column(children: [
    for (var i = 0; i < 2; i++)
      Container(
        height: 128,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: const Color(0xFFF6EFED), borderRadius: BorderRadius.circular(20)),
        child: const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: _maroon))),
      ),
  ]);

  @override
  Widget build(BuildContext context) {
    final all = _items;
    final statuses = <String>[
      'All',
      ...{for (final b in all) b.status}
    ];
    final list = _filter == 'All' ? all : all.where((b) => b.status == _filter).toList();
    final totalValue = all.fold<double>(0, (s, b) => s + _parseRupees(b.amount));
    final confirmed = all.where((b) => _BookingStatusStyle.of(b.status).fg == const Color(0xFF2F7D52)).length;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.white, Color(0xFFFDF6F4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFECE3D8)),
        boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──
          Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_maroon, _deepMaroon],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.30), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: const Icon(Icons.event_note_rounded, color: _gold, size: 23),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Recent Bookings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _maroon, letterSpacing: -0.2)),
                  SizedBox(height: 2),
                  Text('Latest property bookings & client activity',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: _slate, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => context.go('/admin/plot/booking-list'),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_maroon, _deepMaroon]),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 3))],
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('View All', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded, size: 15, color: _gold),
                  ]),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: (_error == null ? const Color(0xFF2F7D52) : const Color(0xFFB4232C)).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(color: _error == null ? const Color(0xFF2F7D52) : const Color(0xFFB4232C), shape: BoxShape.circle),
                ),
                const SizedBox(width: 5),
                Text(_error == null ? 'LIVE' : 'OFFLINE',
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        color: _error == null ? const Color(0xFF2F7D52) : const Color(0xFFB4232C))),
              ]),
            ),
            const SizedBox(width: 8),
            if (_updatedAt != null)
              Text(
                  'Updated ${_updatedAt!.hour % 12 == 0 ? 12 : _updatedAt!.hour % 12}:${_updatedAt!.minute.toString().padLeft(2, '0')} ${_updatedAt!.hour < 12 ? 'AM' : 'PM'}',
                  style: const TextStyle(fontSize: 11, color: _slate, fontWeight: FontWeight.w600)),
            const Spacer(),
            Material(
              color: const Color(0xFFF8F1EF),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _loading ? null : _load,
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: _loading
                      ? const Padding(padding: EdgeInsets.all(9), child: CircularProgressIndicator(strokeWidth: 2, color: _maroon))
                      : const Icon(Icons.refresh_rounded, size: 18, color: _maroon),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 12),

          // ── Summary strip ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_maroon, _deepMaroon],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(children: [
              _summaryItem('TOTAL VALUE', _fmtRupeesShort(totalValue)),
              _vDivider(),
              _summaryItem('BOOKINGS', '${all.length}'),
              _vDivider(),
              _summaryItem('CONFIRMED', '$confirmed'),
            ]),
          ),
          const SizedBox(height: 14),

          // ── Filter chips ──
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: statuses.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final s = statuses[i];
                final sel = s == _filter;
                final count = s == 'All' ? all.length : all.where((b) => b.status == s).length;
                final st = _BookingStatusStyle.of(s);
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _filter = s);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel ? _maroon : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: sel ? _maroon : const Color(0xFFEDE4E2)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (s != 'All') ...[
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(color: sel ? _gold : st.fg, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text('$s  $count', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sel ? Colors.white : _ink)),
                    ]),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // ── List ──
          if (_loading && all.isEmpty)
            _skeleton()
          else if (_error != null && all.isEmpty)
            _stateBox(Icons.cloud_off_rounded, _error!,
                action: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: _maroon, side: const BorderSide(color: _maroon)),
                  onPressed: _load,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w800)),
                ))
          else
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: list.isEmpty
                  ? Container(
                key: const ValueKey('empty'),
                width: double.infinity,
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  color: const Color(0xFFFBF8F6),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(children: [
                  Icon(Icons.event_busy_rounded, size: 40, color: _slate),
                  SizedBox(height: 6),
                  Text('No bookings found', style: TextStyle(fontWeight: FontWeight.w700, color: _slate)),
                ]),
              )
                  : Column(
                key: ValueKey(_filter),
                children: [
                  for (var i = 0; i < list.length; i++)
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: Duration(milliseconds: 300 + i * 90),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, child) => Opacity(
                        opacity: v,
                        child: Transform.translate(offset: Offset(0, (1 - v) * 16), child: child),
                      ),
                      child: _bookingTile(list[i]),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _summaryItem(String title, String value) => Expanded(
    child: Column(children: [
      Text(title, style: const TextStyle(fontSize: 9.5, letterSpacing: 0.8, fontWeight: FontWeight.w700, color: Color(0xFFF3E3B5))),
      const SizedBox(height: 3),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white)),
      ),
    ]),
  );

  Widget _vDivider() => Container(width: 1, height: 30, color: Colors.white24);

  Widget _bookingTile(RecentBookingItem b) {
    final st = _BookingStatusStyle.of(b.status);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openDetails(b),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFECE3D8)),
              boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 4))],
            ),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // status accent
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: st.fg,
                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(20)),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 12, 12, 10),
                    child: Column(children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _propertyImage(b),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                  child: Text(b.customerName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: _ink)),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                  decoration: BoxDecoration(color: st.bg, borderRadius: BorderRadius.circular(20)),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                                    Icon(st.icon, size: 11, color: st.fg),
                                    const SizedBox(width: 3),
                                    Text(b.status, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: st.fg)),
                                  ]),
                                ),
                              ]),
                              const SizedBox(height: 4),
                              Text(b.projectInfo,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _slate)),
                              const SizedBox(height: 8),
                              Wrap(spacing: 6, runSpacing: 6, children: [
                                _metaChip(Icons.location_on_rounded, b.location),
                                _metaChip(Icons.calendar_today_rounded, b.date),
                              ]),
                            ],
                          ),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      Container(height: 1, color: const Color(0xFFF6F0E8)),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(b.bookingNo, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _slate)),
                            const SizedBox(height: 1),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(b.amount, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _maroon)),
                            ),
                          ]),
                        ),
                        _roundAction(Icons.call_rounded, () => _contact(b, call: true)),
                        const SizedBox(width: 8),
                        _roundAction(Icons.chat_rounded, () => _contact(b, call: false)),
                        const SizedBox(width: 8),
                        _roundAction(Icons.arrow_forward_rounded, () => _openDetails(b), filled: true),
                      ]),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _propertyImage(RecentBookingItem b) {
    final fallback = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF8B1A2B), _deepMaroon], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Stack(children: [
        Positioned(right: -14, top: -14, child: Icon(Icons.home_work_rounded, size: 58, color: Colors.white.withValues(alpha: 0.10))),
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.landscape_rounded, color: _gold, size: 22),
              const SizedBox(height: 2),
              Text(b.initials, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1)),
            ]),
          ),
        ),
      ]),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 78,
        height: 82,
        child: Stack(fit: StackFit.expand, children: [
          b.imagePath.isEmpty
              ? fallback
              : Image.network(
            b.imagePath,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback,
            loadingBuilder: (_, child, p) => p == null ? child : fallback,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xCC3A0A10)],
                stops: [0.45, 1],
              ),
            ),
          ),
          Positioned(
            left: 6,
            right: 6,
            bottom: 6,
            child: Text(b.imagePath.isEmpty ? 'Plot ${b.type}' : b.type,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white)),
          ),
        ]),
      ),
    );
  }

  Widget _metaChip(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: const Color(0xFFF8F5F4),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 11, color: _maroon),
      const SizedBox(width: 3),
      Flexible(
        child: Text(text,
            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _slate)),
      ),
    ]),
  );

  Widget _roundAction(IconData icon, VoidCallback onTap, {bool filled = false}) => Material(
    color: filled ? _maroon : const Color(0xFFF8F1EF),
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox(
        width: 36,
        height: 36,
        child: Icon(icon, size: 17, color: filled ? Colors.white : _maroon),
      ),
    ),
  );

  void _contact(RecentBookingItem b, {required bool call}) {
    final m = b.mobile.trim();
    if (m.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${b.customerName}: mobile number is not saved in this booking'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _maroon,
      ));
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFE2D8D6), borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 16),
            CircleAvatar(
              radius: 28,
              backgroundColor: b.avatarBg,
              child: Text(b.initials, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: b.avatarTextColor)),
            ),
            const SizedBox(height: 8),
            Text(b.customerName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _ink)),
            const SizedBox(height: 4),
            Text('+91 $m', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _maroon, letterSpacing: 0.5)),
            const SizedBox(height: 4),
            Text(call ? 'Copy the number and dial' : 'Copy the number and send WhatsApp / SMS',
                style: const TextStyle(fontSize: 12, color: _slate, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _maroon,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: m));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('Mobile $m copied'),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: const Color(0xFF2F7D52),
                  ));
                },
                icon: Icon(call ? Icons.call_rounded : Icons.chat_rounded, size: 19),
                label: const Text('Copy Number', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  void _openDetails(RecentBookingItem b) {
    final st = _BookingStatusStyle.of(b.status);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: const Color(0xFFE2D8D6), borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: b.avatarBg,
                child: Text(b.initials, style: TextStyle(fontWeight: FontWeight.w800, color: b.avatarTextColor)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(b.customerName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink)),
                  Text(b.type, style: const TextStyle(fontSize: 12.5, color: _slate, fontWeight: FontWeight.w600)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: st.bg, borderRadius: BorderRadius.circular(20)),
                child: Text(b.status, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: st.fg)),
              ),
            ]),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_maroon, _deepMaroon]),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(children: [
                const Icon(Icons.currency_rupee_rounded, color: _gold),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Booking Amount',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(b.amount, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            _detailRow(Icons.confirmation_number_rounded, 'Booking No.', b.bookingNo),
            _detailRow(Icons.apartment_rounded, 'Property', b.projectInfo),
            _detailRow(Icons.grid_view_rounded, 'Plot', b.plotNo),
            _detailRow(Icons.location_on_rounded, 'Location', b.location),
            _detailRow(Icons.calendar_today_rounded, 'Booking Date', b.date),
            if (b.plotSize.isNotEmpty) _detailRow(Icons.straighten_rounded, 'Plot Size', b.plotSize),
            if (b.associate.isNotEmpty) _detailRow(Icons.badge_rounded, 'Associate', b.associate),
            if (b.mobile.isNotEmpty) _detailRow(Icons.phone_rounded, 'Mobile', b.mobile),
            if (b.paymentPlan.isNotEmpty) _detailRow(Icons.event_repeat_rounded, 'Payment Plan', b.paymentPlan),
            if (b.paid > 0 || b.balance > 0) ...[
              _detailRow(Icons.check_circle_rounded, 'Paid', _inr(b.paid)),
              _detailRow(Icons.account_balance_wallet_rounded, 'Balance', _inr(b.balance)),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _maroon,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  Navigator.pop(sheetCtx);
                  context.go('/admin/plot/booking-list');
                },
                icon: const Icon(Icons.list_alt_rounded, size: 19),
                label: const Text('Open Booking List', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(children: [
      Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(color: _gold.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 16, color: _maroon),
      ),
      const SizedBox(width: 10),
      Text(label, style: const TextStyle(fontSize: 13, color: _slate, fontWeight: FontWeight.w600)),
      const SizedBox(width: 10),
      Expanded(
        child: Text(value,
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.5, color: _ink, fontWeight: FontWeight.w800)),
      ),
    ]),
  );
}

// ════════════════════════════════════════════════════════════════════
//  PREMIUM REVENUE OVERVIEW CHART  (Adi Shakti – Admin Dashboard)
//  Needs: import 'package:flutter/services.dart';  (HapticFeedback)
// ════════════════════════════════════════════════════════════════════

class _RevPoint {
  final String label;
  final String fullLabel;
  final double lakh; // amount in Lakh
  final int bookings;
  const _RevPoint(this.label, this.fullLabel, this.lakh, this.bookings);
}

class _RevPeriod {
  final String tab;
  final String compareText;
  final double previousTotal; // previous period total (Lakh) for growth %
  final List<_RevPoint> points;
  const _RevPeriod(this.tab, this.compareText, this.previousTotal, this.points);
}

String _fmtLakh(double lakh, {bool short = false}) {
  if (lakh >= 100) {
    final cr = lakh / 100;
    return short ? '₹${cr.toStringAsFixed(cr >= 10 ? 0 : 1)}Cr' : '₹ ${cr.toStringAsFixed(2)} Cr';
  }
  if (short) return '₹${lakh.toStringAsFixed(lakh % 1 == 0 ? 0 : 1)}L';
  return '₹ ${lakh.toStringAsFixed(1)} L';
}

class InteractiveRevenueChartCard extends StatefulWidget {
  const InteractiveRevenueChartCard({super.key});

  @override
  State<InteractiveRevenueChartCard> createState() => _InteractiveRevenueChartCardState();
}

class _InteractiveRevenueChartCardState extends State<InteractiveRevenueChartCard> with SingleTickerProviderStateMixin {
  static const _maroon = Color(0xFF6B0F1A);
  static const _deepMaroon = Color(0xFF3A0A10);
  static const _gold = Color(0xFFC9A24A);
  static const _slate = Color(0xFF7D6E6A);

  // LIVE data from GET /bookings  (Revenue = booking value, cancelled excluded)
  List<_RevPeriod> _periods = _emptyPeriods();
  bool _loading = true;
  String? _error;

  static const _dayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _dayFull = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  static const _monShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const _monFull = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

  static List<_RevPeriod> _emptyPeriods() => const [
    _RevPeriod('Week', 'vs last week', 0, [_RevPoint('-', '-', 0, 0), _RevPoint('-', '-', 0, 0)]),
    _RevPeriod('Month', 'vs last month', 0, [_RevPoint('-', '-', 0, 0), _RevPoint('-', '-', 0, 0)]),
    _RevPeriod('Year', 'vs last year', 0, [_RevPoint('-', '-', 0, 0), _RevPoint('-', '-', 0, 0)]),
    _RevPeriod('All', 'all-time growth', 0, [_RevPoint('-', '-', 0, 0), _RevPoint('-', '-', 0, 0)]),
  ];

  static DateTime? _parseDate(String s) {
    final iso = DateTime.tryParse(s);
    if (iso != null) return iso.toLocal();
    final m = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})').firstMatch(s);
    return m == null ? null : DateTime(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!));
  }

  /// Builds Week / Month / Year / All from bookings
  static List<_RevPeriod> _build(List<(DateTime, double)> b) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    double sum(bool Function(DateTime d) f) => b.where((x) => f(x.$1)).fold<double>(0, (a, x) => a + x.$2) / 100000;
    int cnt(bool Function(DateTime d) f) => b.where((x) => f(x.$1)).length;
    DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);

    // Week: this week Monday -> Sunday (days after today stay 0)
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final week = <_RevPoint>[];
    for (var i = 0; i < 7; i++) {
      final d = monday.add(Duration(days: i));
      bool f(DateTime x) => day(x) == d;
      week.add(_RevPoint(_dayShort[i], '${_dayFull[i]}, ${d.day} ${_monShort[d.month - 1]}', sum(f), cnt(f)));
    }
    // fair compare: last week Monday -> same weekday as today
    final prevMon = monday.subtract(const Duration(days: 7));
    final prevSameDay = today.subtract(const Duration(days: 7));
    final prevWeek = sum((x) => !day(x).isBefore(prevMon) && !day(x).isAfter(prevSameDay));

    // Month: weeks of the current month (1-7, 8-14, 15-21, 22-28, 29-end)
    final lastDay = DateTime(now.year, now.month + 1, 0).day;
    final month = <_RevPoint>[];
    for (var w = 0; w * 7 < lastDay; w++) {
      final from = w * 7 + 1;
      final to = (from + 6).clamp(1, lastDay);
      bool f(DateTime x) => x.year == now.year && x.month == now.month && x.day >= from && x.day <= to;
      month.add(_RevPoint('Wk ${w + 1}', 'Week ${w + 1} ($from–$to ${_monShort[now.month - 1]})', sum(f), cnt(f)));
    }
    // fair compare: last month 1st -> same date
    final pm = DateTime(now.year, now.month - 1, 1);
    final prevMonth = sum((x) => x.year == pm.year && x.month == pm.month && x.day <= now.day);

    // Year: Jan -> current month
    final year = <_RevPoint>[
      for (var m = 1; m <= now.month; m++)
        _RevPoint(_monShort[m - 1], '${_monFull[m - 1]} ${now.year}', sum((x) => x.year == now.year && x.month == m),
            cnt((x) => x.year == now.year && x.month == m)),
    ];
    // fair compare: last year Jan 1 -> same date
    final prevYear = sum((x) => x.year == now.year - 1 && !day(x).isAfter(DateTime(now.year - 1, now.month, now.day)));

    // All: year-wise from first booking year
    final firstYear = b.isEmpty ? now.year : b.map((x) => x.$1.year).reduce(math.min);
    final all = <_RevPoint>[
      for (var y = math.min(firstYear, now.year - 1); y <= now.year; y++)
        _RevPoint('$y', 'Year $y', sum((x) => x.year == y), cnt((x) => x.year == y)),
    ];

    // a line needs at least 2 points
    List<_RevPoint> two(List<_RevPoint> p) => p.length >= 2 ? p : [const _RevPoint('', 'Start', 0, 0), ...p];

    return [
      _RevPeriod('Week', 'vs last week', prevWeek, two(week)),
      _RevPeriod('Month', 'vs last month', prevMonth, two(month)),
      _RevPeriod('Year', 'vs last year', prevYear, two(year)),
      _RevPeriod('All', 'all-time growth', 0, two(all)),
    ];
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await BookingService.getBookings();
      final data = <(DateTime, double)>[];
      for (final r in list) {
        if (r.status.toLowerCase().contains('cancel')) continue;
        final d = _parseDate(r.bookingDate) ?? _parseDate(bkStr(r.raw, ['createdAt']));
        if (d == null) continue;
        data.add((d, r.totalAmount > 0 ? r.totalAmount : r.bookingAmount));
      }
      if (!mounted) return;
      final p = _build(data);
      setState(() {
        _periods = p;
        _activeIndex = _bestIndex(p[_periodIndex].points);
      });
      _anim.forward(from: 0);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// select the peak point (or last one) by default
  static int _bestIndex(List<_RevPoint> p) {
    var best = p.length - 1;
    for (var i = 0; i < p.length; i++) {
      if (p[i].lakh > p[best].lakh) best = i;
    }
    return best;
  }

  int _periodIndex = 0;
  int _activeIndex = 3;
  late final AnimationController _anim;

  static const double _leftPad = 44;
  static const double _rightPad = 18;
  static const double _topPad = 64;
  static const double _bottomPad = 30;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
    _load();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  _RevPeriod get _period => _periods[_periodIndex];

  void _changePeriod(int i) {
    if (i == _periodIndex) return;
    HapticFeedback.selectionClick();
    setState(() {
      _periodIndex = i;
      _activeIndex = _bestIndex(_periods[i].points);
    });
    _anim.forward(from: 0);
  }

  void _select(int i) {
    if (i == _activeIndex) return;
    HapticFeedback.selectionClick();
    setState(() => _activeIndex = i);
  }

  static double _niceMax(double raw) {
    if (raw <= 0) return 1;
    final roughStep = raw / 4;
    final mag = _pow10((roughStep).floor().toString().length - 1);
    final norm = roughStep / mag;
    final step = (norm <= 1
        ? 1
        : norm <= 2
        ? 2
        : norm <= 2.5
        ? 2.5
        : norm <= 5
        ? 5
        : 10) *
        mag;
    return step * 4;
  }

  static double _pow10(int e) {
    var r = 1.0;
    for (var i = 0; i < e; i++) {
      r *= 10;
    }
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final pts = _period.points;
    final idx = _activeIndex.clamp(0, pts.length - 1);
    final active = pts[idx];
    final total = pts.fold<double>(0, (s, p) => s + p.lakh);
    final bookings = pts.fold<int>(0, (s, p) => s + p.bookings);
    final peak = pts.reduce((a, b) => a.lakh >= b.lakh ? a : b);
    final firstNonZero = pts.firstWhere((p) => p.lakh > 0, orElse: () => pts.first);
    // null = nothing to compare with (previous period had no bookings)
    final double? growth = _period.previousTotal > 0
        ? ((total - _period.previousTotal) / _period.previousTotal) * 100
        : (_period.tab == 'All' && firstNonZero.lakh > 0 && pts.last.lakh > 0 && !identical(firstNonZero, pts.last))
        ? ((pts.last.lakh - firstNonZero.lakh) / firstNonZero.lakh) * 100
        : null;
    final isUp = (growth ?? 0) >= 0;
    final maxY = _niceMax(peak.lakh * 1.1);

    return Semantics(
      label: 'Revenue Overview ${active.fullLabel}: ${_fmtLakh(active.lakh)}, ${active.bookings} bookings',
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFFECE3D8)),
          boxShadow: [
            BoxShadow(color: _maroon.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 10)),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_maroon, _deepMaroon],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.30), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: const Icon(Icons.insights_rounded, color: _gold, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Revenue Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _maroon, letterSpacing: -0.2)),
                      SizedBox(height: 2),
                      Text('Business growth & bookings performance',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: _slate, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                Material(
                  color: const Color(0xFFF8F1EF),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _loading ? null : _load,
                    child: SizedBox(
                      width: 34,
                      height: 34,
                      child: _loading
                          ? const Padding(padding: EdgeInsets.all(9), child: CircularProgressIndicator(strokeWidth: 2, color: _maroon))
                          : Icon(_error == null ? Icons.refresh_rounded : Icons.cloud_off_rounded,
                          size: 18, color: _error == null ? _maroon : const Color(0xFFB4232C)),
                    ),
                  ),
                ),
              ],
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Could not load live data: $_error  (pull to refresh)',
                    style: const TextStyle(fontSize: 11, color: Color(0xFFB4232C), fontWeight: FontWeight.w600)),
              ),
            const SizedBox(height: 16),

            // ── Segmented period control ──
            Container(
              height: 40,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F3F1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _gold.withValues(alpha: 0.18)),
              ),
              child: LayoutBuilder(builder: (context, c) {
                final w = c.maxWidth / _periods.length;
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      left: w * _periodIndex,
                      top: 0,
                      bottom: 0,
                      width: w,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [_maroon, _deepMaroon]),
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 3))],
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(_periods.length, (i) {
                        final sel = i == _periodIndex;
                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _changePeriod(i),
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 200),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
                                  color: sel ? Colors.white : _slate,
                                ),
                                child: Text(_periods[i].tab),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                );
              }),
            ),
            const SizedBox(height: 18),

            // ── Total + growth ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('TOTAL REVENUE', style: TextStyle(fontSize: 10.5, letterSpacing: 1.1, fontWeight: FontWeight.w800, color: _slate)),
                      const SizedBox(height: 4),
                      TweenAnimationBuilder<double>(
                        key: ValueKey(_periodIndex),
                        tween: Tween(begin: 0, end: total),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) => Text(
                          _fmtLakh(v),
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF2B1D1F), letterSpacing: -0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isUp ? const Color(0xFFE6F2EA) : const Color(0xFFFBEFEF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(isUp ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                            size: 15, color: isUp ? const Color(0xFF2F7D52) : const Color(0xFFB4232C)),
                        const SizedBox(width: 3),
                        Text(growth == null ? (total > 0 ? 'New' : '0%') : '${isUp ? '+' : ''}${growth.toStringAsFixed(1)}%',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w800, color: isUp ? const Color(0xFF2F7D52) : const Color(0xFFB4232C))),
                      ]),
                    ),
                    const SizedBox(height: 4),
                    Text(_period.compareText, style: const TextStyle(fontSize: 10.5, color: _slate)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ── Mini stats ──
            Row(children: [
              _miniStat(Icons.event_available_rounded, 'Bookings', '$bookings'),
              const SizedBox(width: 8),
              _miniStat(Icons.speed_rounded, 'Average', _fmtLakh(total / pts.length, short: true)),
              const SizedBox(width: 8),
              _miniStat(Icons.emoji_events_rounded, 'Peak', peak.label),
            ]),
            const SizedBox(height: 8),

            // ── Chart ──
            SizedBox(
              height: 250,
              child: LayoutBuilder(builder: (context, c) {
                final w = c.maxWidth;
                const h = 250.0;
                final usableW = w - _leftPad - _rightPad;
                final chartH = h - _topPad - _bottomPad;
                final step = pts.length > 1 ? usableW / (pts.length - 1) : 0.0;
                double xAt(int i) => _leftPad + step * i;
                double yAt(double v) => _topPad + chartH * (1 - (v / maxY).clamp(0.0, 1.0));

                int nearest(double dx) {
                  var best = 0;
                  var bestD = double.infinity;
                  for (var i = 0; i < pts.length; i++) {
                    final d = (dx - xAt(i)).abs();
                    if (d < bestD) {
                      bestD = d;
                      best = i;
                    }
                  }
                  return best;
                }

                const tipW = 168.0;
                const tipH = 92.0;
                final px = xAt(idx);
                final py = yAt(active.lakh);
                final tipLeft = (px - tipW / 2).clamp(0.0, w - tipW);
                // above the point; if no room, show it below the point
                final above = py - tipH - 12 >= 0;
                final tipTop = above ? py - tipH - 12 : py + 14;
                final arrowX = (px - tipLeft - 7).clamp(12.0, tipW - 26);
                final share = total > 0 ? active.lakh / total * 100 : 0.0;

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _select(nearest(d.localPosition.dx)),
                  onHorizontalDragUpdate: (d) => _select(nearest(d.localPosition.dx)),
                  child: AnimatedBuilder(
                    animation: _anim,
                    builder: (context, _) {
                      final t = Curves.easeOutCubic.transform(_anim.value);
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _PremiumRevenueChartPainter(
                                values: pts.map((p) => p.lakh).toList(),
                                maxY: maxY,
                                activeIndex: idx,
                                progress: t,
                                leftPad: _leftPad,
                                rightPad: _rightPad,
                                topPad: _topPad,
                                bottomPad: _bottomPad,
                              ),
                            ),
                          ),

                          // Tooltip (follows the selected point, arrow points exactly at it)
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            left: tipLeft,
                            top: tipTop + (1 - t) * 20,
                            width: tipW,
                            height: tipH + 8,
                            child: Opacity(
                              opacity: t,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 180),
                                transitionBuilder: (c, a) =>
                                    ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(a), child: FadeTransition(opacity: a, child: c)),
                                child: Stack(
                                  key: ValueKey('$_periodIndex-$idx'),
                                  clipBehavior: Clip.none,
                                  children: [
                                    Positioned(
                                      left: 0,
                                      right: 0,
                                      top: above ? 0 : 8,
                                      height: tipH,
                                      child: Container(
                                        padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                              colors: [_maroon, _deepMaroon], begin: Alignment.topLeft, end: Alignment.bottomRight),
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(color: _gold.withValues(alpha: 0.85), width: 1),
                                          boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6))],
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(children: [
                                              const Icon(Icons.calendar_today_rounded, size: 11, color: Color(0xFFF3E3B5)),
                                              const SizedBox(width: 5),
                                              Expanded(
                                                child: Text(active.fullLabel.toUpperCase(),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                        fontSize: 9.5, letterSpacing: 0.8, fontWeight: FontWeight.w800, color: Color(0xFFF3E3B5))),
                                              ),
                                            ]),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Text(_fmtLakh(active.lakh),
                                                  style: const TextStyle(
                                                      fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.3)),
                                            ),
                                            Row(children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                decoration:
                                                BoxDecoration(color: _gold.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(20)),
                                                child: Text('${active.bookings} Booking${active.bookings == 1 ? '' : 's'}',
                                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFFF3E3B5))),
                                              ),
                                              const Spacer(),
                                              Text('${share.toStringAsFixed(share >= 10 || share == 0 ? 0 : 1)}% of total',
                                                  style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: Colors.white70)),
                                            ]),
                                          ],
                                        ),
                                      ),
                                    ),
                                    // arrow
                                    Positioned(
                                      left: arrowX,
                                      top: above ? tipH - 1 : 1,
                                      child: Transform.rotate(
                                        angle: above ? 0 : math.pi,
                                        child: ClipPath(
                                          clipper: _TriangleClipper(),
                                          child: Container(width: 14, height: 8, color: above ? _deepMaroon : _maroon),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // X-axis labels (exactly under each point)
                          ...List.generate(pts.length, (i) {
                            final sel = i == idx;
                            return Positioned(
                              left: xAt(i) - 28,
                              width: 56,
                              bottom: 0,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _select(i),
                                child: Center(
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: sel ? _maroon : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(pts[i].label,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
                                          color: sel ? Colors.white : const Color(0xFFB8ABA5),
                                        )),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      );
                    },
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniStat(IconData icon, String title, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xFFFBF8F6),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFECE3D8)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(color: _gold.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 14, color: _maroon),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 9.5, color: _slate, fontWeight: FontWeight.w600)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF2B1D1F))),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _PremiumRevenueChartPainter extends CustomPainter {
  final List<double> values;
  final double maxY;
  final int activeIndex;
  final double progress;
  final double leftPad, rightPad, topPad, bottomPad;

  _PremiumRevenueChartPainter({
    required this.values,
    required this.maxY,
    required this.activeIndex,
    required this.progress,
    required this.leftPad,
    required this.rightPad,
    required this.topPad,
    required this.bottomPad,
  });

  static const _maroon = Color(0xFF6B0F1A);
  static const _gold = Color(0xFFC9A24A);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final chartW = size.width - leftPad - rightPad;
    final chartH = size.height - topPad - bottomPad;
    final baseY = topPad + chartH;
    final step = values.length > 1 ? chartW / (values.length - 1) : 0.0;

    Offset pt(int i) => Offset(leftPad + step * i, topPad + chartH * (1 - ((values[i] * progress) / maxY).clamp(0.0, 1.0)));

    // ── Grid + Y labels ──
    final gridPaint = Paint()
      ..color = const Color(0xFFEDE7E5)
      ..strokeWidth = 1;
    for (var g = 0; g <= 4; g++) {
      final y = topPad + chartH * (g / 4);
      var x = leftPad;
      while (x < size.width - rightPad) {
        canvas.drawLine(Offset(x, y), Offset((x + 4).clamp(0, size.width - rightPad), y), gridPaint);
        x += 8;
      }
      final v = maxY * (1 - g / 4);
      final tp = TextPainter(
        text: TextSpan(
          text: g == 4 ? '0' : _fmtLakh(v, short: true),
          style: const TextStyle(fontSize: 10, color: Color(0xFFB8ABA5), fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftPad - tp.width - 8, y - tp.height / 2));
    }

    // ── Smooth path (no overshoot) ──
    final line = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 0; i < values.length - 1; i++) {
      final a = pt(i), b = pt(i + 1);
      final mx = (a.dx + b.dx) / 2;
      line.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }

    final area = Path.from(line)
      ..lineTo(pt(values.length - 1).dx, baseY)
      ..lineTo(pt(0).dx, baseY)
      ..close();

    final rect = Rect.fromLTWH(leftPad, topPad, chartW, chartH);
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_maroon.withValues(alpha: 0.22), _gold.withValues(alpha: 0.08), Colors.white.withValues(alpha: 0)],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );

    // Glow under line
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..color = _maroon.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    // Main gradient line
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = const LinearGradient(colors: [_maroon, Color(0xFF9B2335), _gold]).createShader(rect),
    );

    // ── Selected vertical guide ──
    final sel = pt(activeIndex.clamp(0, values.length - 1));
    final guide = Paint()
      ..color = _gold.withValues(alpha: 0.7)
      ..strokeWidth = 1.4;
    var gy = sel.dy + 10;
    while (gy < baseY) {
      canvas.drawLine(Offset(sel.dx, gy), Offset(sel.dx, (gy + 4).clamp(0, baseY)), guide);
      gy += 7;
    }

    // ── Points ──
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
            ..color = _maroon.withValues(alpha: 0.75));
    }

    // Active point: glow + gold ring + maroon core
    canvas.drawCircle(sel, 16, Paint()..color = _gold.withValues(alpha: 0.18));
    canvas.drawCircle(sel, 10, Paint()..color = _gold.withValues(alpha: 0.35));
    canvas.drawCircle(sel, 7, Paint()..color = Colors.white);
    canvas.drawCircle(sel, 5, Paint()..color = _maroon);
  }

  @override
  bool shouldRepaint(covariant _PremiumRevenueChartPainter old) =>
      old.values != values || old.activeIndex != activeIndex || old.progress != progress || old.maxY != maxY;
}

// ════════════════════════════════════════════════════════════════════
//  DASHBOARD BRAND FOOTER (Logo)
// ════════════════════════════════════════════════════════════════════

class _DashboardBrandFooter extends StatelessWidget {
  const _DashboardBrandFooter();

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
          // Gold ornament divider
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

          // Logo directly on page background (no box)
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
          const Text(
            'Admin Portal • v1.0.0',
            style: TextStyle(fontSize: 10, color: _slate, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  PREMIUM TOP BAR (logo, name, notification bell, profile avatar)
// ════════════════════════════════════════════════════════════════════

class _PremiumAdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _PremiumAdminAppBar({
    required this.portalLabel,
    this.pageTitle,
    required this.onBellTap,
    required this.onAvatarTap,
    this.notificationCount = 3,
  });

  final String portalLabel;

  /// null = Dashboard (shows Good Morning/Afternoon). Other tabs = page name (e.g. 'Properties').
  final String? pageTitle;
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
                      // Menu
                      _squareButton(
                        icon: Icons.menu_rounded,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          Scaffold.of(context).openDrawer();
                        },
                      ),
                      const SizedBox(width: 10),

                      // Logo
                      Image.asset(
                        AppAssets.logo,
                        height: 42,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(Icons.home_work_rounded, color: _maroon, size: 30),
                      ),
                      const SizedBox(width: 8),

                      // Name + greeting
                      Expanded(child: _GreetingTitle(portalLabel: portalLabel, pageTitle: pageTitle)),
                      const SizedBox(width: 8),

                      // Bell
                      _PulseBell(count: notificationCount, onTap: onBellTap),
                      const SizedBox(width: 10),

                      // Avatar with gradient ring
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
                                  child: FutureBuilder<String>(
                                    future: sessionInitials(fallback: 'AD'),
                                    builder: (context, snapshot) {
                                      final text = snapshot.data ?? '';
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
              // Gold hairline at the bottom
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
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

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

/// Premium greeting shown next to the logo (same on Admin / Associate / Customer).
class _GreetingTitle extends StatelessWidget {
  const _GreetingTitle({required this.portalLabel, this.pageTitle});
  final String portalLabel;
  final String? pageTitle;

  static const _gGold = Color(0xFFC9A24A);
  static const _gGoldDark = Color(0xFF9C7A2E);

  @override
  Widget build(BuildContext context) {
    final h = DateTime.now().hour;
    String greet;
    IconData icon;
    if (h < 12) {
      greet = 'Good Morning';
      icon = Icons.wb_twilight_rounded;
    } else if (h < 17) {
      greet = 'Good Afternoon';
      icon = Icons.wb_sunny_rounded;
    } else {
      greet = 'Good Evening';
      icon = Icons.nightlight_round;
    }
    // On other tabs (Properties / Associates / Clients ...) show the page name instead of the greeting
    final title = (pageTitle ?? '').trim();
    // Dashboard: no greeting / no ADMIN badge (clean top bar)
    if (title.isEmpty) return const SizedBox.shrink();
    greet = title;
    icon = _pageIcon(title);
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
            greet,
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
