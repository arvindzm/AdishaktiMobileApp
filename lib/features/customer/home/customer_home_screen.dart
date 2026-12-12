import 'package:material_ui/material_ui.dart';
import '../profile/services/customer_profile_service.dart';
import '../reports/models/customer_reports_model.dart';
import '../reports/services/customer_reports_service.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../shared/presentation/notifications_screen.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/storage/session_storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/dashboard_stat_card.dart';
import '../../../shared/widgets/offer_carousel_slider.dart';
import '../../admin/common/widgets/admin_drawer.dart';
import '../common/widgets/customer_drawer.dart';
import '../common/widgets/customer_id_card.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  int _currentNavIndex = 0;
  String _customerName = 'Customer Partner';
  String _customerId = '';
  bool _isLoadingStats = true;

  int _totalBookings = 0;
  int _registeredBookings = 0;
  int _pendingBookings = 0;
  int _cancelledBookings = 0;

  /// Customer ki asli bookings (backend se)
  List<CustomerBookingDetailRecord> _myBookings = [];
  bool _bookingsAreDemo = false;

  List<Map<String, String>> get _recentBookings => [
        for (final b in _myBookings.take(3))
          {
            'bookingNo': b.bookingNo,
            'siteName': b.siteName,
            'plotNo': [b.plotInfo, b.sector].where((x) => x.isNotEmpty).join(' • '),
            'date': b.bookingDate,
            'amount': b.bookingAmount,
            'paid': b.paidAmount,
            'status': b.status,
          },
      ];

  Future<void> _loadBookings() async {
    try {
      final list = await CustomerReportsService.fetchBookingDetails();
      if (!mounted) return;
      bool st(CustomerBookingDetailRecord b, List<String> words) =>
          words.any((w) => b.status.toLowerCase().contains(w));
      setState(() {
        _myBookings = list;
        _bookingsAreDemo = CustomerReportsService.lastBookingsWereDemo;
        _totalBookings = list.length;
        _cancelledBookings = list.where((b) => st(b, ['cancel'])).length;
        _registeredBookings = list.where((b) => st(b, ['regist', 'confirm', 'complet', 'allot'])).length;
        _pendingBookings = _totalBookings - _cancelledBookings - _registeredBookings;
      });
    } catch (_) {}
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
    _loadCustomerProfile();
    _loadBookings();
  }

  Future<void> _loadCustomerProfile() async {
    setState(() => _isLoadingStats = true);
    try {
      final userId = await SessionStorage.getUserId();
      if (userId != null && userId.isNotEmpty) {
        if (!mounted) return;
        final saved = (await SessionStorage.getUserName() ?? '').trim();
        if (!mounted) return;
        setState(() {
          _customerId = userId;
          _customerName = saved.isNotEmpty ? saved : userId;
          _isLoadingStats = false;
        });
        // Load the customer's OWN name from the server (never another customer's).
        try {
          final p = await CustomerProfileService.fetchProfile();
          if (!mounted) return;
          if (p.fullName.trim().isNotEmpty) {
            setState(() => _customerName = p.fullName.trim());
          }
        } catch (_) {}
        return;
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _isLoadingStats = false;
    });
  }

  void _showProfileModal(BuildContext context) {
    showPremiumProfileSheet(
      context,
      roleLabel: 'Customer',
      fallbackName: _customerName,
      fallbackId: _customerId,
      actions: const [
        PremiumProfileAction(Icons.manage_accounts_outlined, 'Account Settings', 'Edit profile photo & change password', '/settings'),
        PremiumProfileAction(Icons.notifications_none_rounded, 'Notifications', 'Booking & payment updates', '/notifications'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const CustomerDrawer(),
      appBar: _PremiumTopBar(
        portalLabel: 'CUSTOMER',
        pageTitle: _currentNavIndex == 0 ? null : const ['Properties', 'Bookings', 'Profile'][(_currentNavIndex - 1).clamp(0, 2)],
        fallbackInitials: 'CU',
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
            _buildProfileTab(context),
          ],
        ),
      ),
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  // Tab 0: Customer Dashboard Content
  Widget _buildDashboardTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        // 1. Promotional Offer Carousel Slider
        const OfferCarouselSlider(),
        const SizedBox(height: 20),

        // 2. Dashboard Statistics Cards (Total, Registered, Pending, Cancelled)
        const Text(
          'Booking Overview',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text),
        ),
        const SizedBox(height: 12),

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
                _CustomerStatCard(
                  title: 'TOTAL BOOKINGS',
                  value: _isLoadingStats ? '...' : '$_totalBookings',
                  subtitle: 'All customer bookings',
                  gradientColors: const [Color(0xFF3A0A10), Color(0xFF6B0F1A), Color(0xFFB7832F)],
                  icon: Icons.format_list_bulleted_rounded,
                  onTap: () => setState(() => _currentNavIndex = 2),
                ),
                _CustomerStatCard(
                  title: 'REGISTERED BOOKINGS',
                  value: _isLoadingStats ? '...' : '$_registeredBookings',
                  subtitle: 'Confirmed & Registered',
                  gradientColors: const [Color(0xFFB7832F), Color(0xFFB7832F), Color(0xFF8A6420)],
                  icon: Icons.check_circle_outline_rounded,
                  onTap: () => setState(() => _currentNavIndex = 2),
                ),
                _CustomerStatCard(
                  title: 'PENDING BOOKINGS',
                  value: _isLoadingStats ? '...' : '$_pendingBookings',
                  subtitle: 'Awaiting Final Verification',
                  gradientColors: const [Color(0xFF3F5E78), Color(0xFF3F5E78), Color(0xFF3A0A10)],
                  icon: Icons.hourglass_top_rounded,
                  onTap: () => setState(() => _currentNavIndex = 2),
                ),
                _CustomerStatCard(
                  title: 'CANCELLED BOOKINGS',
                  value: _isLoadingStats ? '...' : '$_cancelledBookings',
                  subtitle: 'Cancelled Records',
                  gradientColors: const [Color(0xFF5E4E4A), Color(0xFF2B1D1F), Color(0xFF2B1D1F)],
                  icon: Icons.cancel_outlined,
                  onTap: () => setState(() => _currentNavIndex = 2),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),

        // 3. Recent Bookings Section (Premium)
        _PremiumRecentBookings(
          bookings: _recentBookings,
          onViewAll: () => setState(() => _currentNavIndex = 2),
        ),
        const SizedBox(height: 36),

        // Brand Footer (Logo)
        const _DashboardBrandFooter(portalName: 'Customer Portal'),
        const SizedBox(height: 100), // Bottom padding for floating bottom nav bar
      ],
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
          'My Plot Booking Details',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.text),
        ),
        const SizedBox(height: 16),
        const OfferCarouselSlider(category: 'booking'),
        const SizedBox(height: 16),
        if (_bookingsAreDemo)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFFBF3E4), borderRadius: BorderRadius.circular(10)),
            child: const Text('Could not connect to the server – showing demo data.',
                style: TextStyle(fontSize: 12, color: Color(0xFF8A6420))),
          ),
        if (_myBookings.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('You have no bookings yet.', style: TextStyle(color: AppColors.muted)),
            ),
          ),
        for (final b in _myBookings) _bookingCard(b),
        const SizedBox(height: 100),
      ],
    );
  }

  Widget _bookingCard(CustomerBookingDetailRecord b) {
    final st = b.status.toLowerCase();
    final color = st.contains('cancel')
        ? const Color(0xFFB4232C)
        : (st.contains('pend') || st.contains('hold'))
            ? const Color(0xFFB7832F)
            : const Color(0xFF2F7D52);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.plotInfo.isEmpty ? b.bookingNo : b.plotInfo,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text([b.siteName, b.sector, b.block].where((x) => x.isNotEmpty).join(', '),
                          style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      Text('${b.bookingNo} • ${b.bookingDate}', style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                    ],
                  ),
                ),
                Chip(
                  label: Text(b.status, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
                  backgroundColor: color.withValues(alpha: 0.12),
                ),
              ],
            ),
            const Divider(height: 24),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 6,
              children: [
                Text('Total Price: ${b.bookingAmount}', style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('Paid: ${b.paidAmount}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2F7D52))),
                Text('Due: ${b.dueAmount}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFB4232C))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Tab 3: Profile Tab with Premium Customer ID Card
  Widget _buildProfileTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const CustomerIdCard(),
        const SizedBox(height: 20),

        ListTile(
          leading: const Icon(Icons.manage_accounts_outlined, color: AppColors.maroon),
          title: const Text('Account Settings', style: TextStyle(fontWeight: FontWeight.bold)),
          subtitle: const Text('Edit profile photo & change password'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/settings'),
        ),
        const SizedBox(height: 100),
      ],
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return _PremiumBottomNavBar(
      currentIndex: _currentNavIndex,
      items: [
        _NavItemData(Icons.dashboard_outlined, Icons.dashboard_rounded, 'Dashboard',
                () => setState(() => _currentNavIndex = 0)),
        _NavItemData(Icons.home_work_outlined, Icons.home_work_rounded, 'Properties',
                () => setState(() => _currentNavIndex = 1)),
        _NavItemData(Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Bookings',
                () => setState(() => _currentNavIndex = 2)),
        _NavItemData(Icons.person_outline_rounded, Icons.person_rounded, 'Profile',
                () => setState(() => _currentNavIndex = 3)),
      ],
    );
  }
}

class _PremiumRecentBookings extends StatelessWidget {
  const _PremiumRecentBookings({required this.bookings, required this.onViewAll});

  final List<Map<String, String>> bookings;
  final VoidCallback onViewAll;

  static const _maroon = Color(0xFF6B0F1A);
  static const _deep = Color(0xFF3A0A10);
  static const _gold = Color(0xFFC9A24A);
  static const _goldLight = Color(0xFFF3E3B5);
  static const _ink = Color(0xFF2B1D1F);
  static const _slate = Color(0xFF7D6E6A);

  static double _num(String? s) => double.tryParse((s ?? '').replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;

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

  static Color _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'confirmed':
      case 'registered':
      case 'completed':
        return const Color(0xFF2F7D52);
      case 'cancelled':
      case 'canceled':
        return const Color(0xFFB4232C);
      default:
        return const Color(0xFFB7832F);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Header ──
        Row(
          children: [
            Container(
              width: 4,
              height: 22,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_gold, _maroon], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Recent Plot Bookings',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: _ink, letterSpacing: -0.2),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: onViewAll,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _maroon.withValues(alpha: 0.25)),
                    color: _maroon.withValues(alpha: 0.04),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('View All', style: TextStyle(color: _maroon, fontSize: 12, fontWeight: FontWeight.w800)),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded, size: 14, color: _maroon),
                  ]),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (bookings.isEmpty)
          _emptyState()
        else
          for (var i = 0; i < bookings.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            _bookingCard(context, bookings[i]),
          ],
      ],
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _gold.withValues(alpha: 0.3)),
        boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.06), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Column(children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [_gold.withValues(alpha: 0.28), _gold.withValues(alpha: 0.08)]),
          ),
          child: const Icon(Icons.home_work_outlined, size: 30, color: _maroon),
        ),
        const SizedBox(height: 12),
        const Text('No bookings yet', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: _ink)),
        const SizedBox(height: 4),
        const Text('Your plot bookings will appear here',
            textAlign: TextAlign.center, style: TextStyle(color: _slate, fontSize: 12)),
      ]),
    );
  }

  Widget _bookingCard(BuildContext context, Map<String, String> b) {
    final status = b['status'] ?? '';
    final sc = _statusColor(status);
    final total = _num(b['amount']);
    final paid = _num(b['paid']);
    final pct = total > 0 ? (paid / total).clamp(0.0, 1.0) : 0.0;
    final balance = (total - paid).clamp(0.0, double.infinity);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _gold.withValues(alpha: 0.28)),
        boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.07), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Top: maroon band ──
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [_maroon, _deep], begin: Alignment.topLeft, end: Alignment.bottomRight),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_goldLight, _gold], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: _gold.withValues(alpha: 0.4), blurRadius: 10)],
                  ),
                  child: const Icon(Icons.home_work_rounded, color: _deep, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b['plotNo'] ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      Row(children: [
                        const Icon(Icons.location_on_rounded, size: 13, color: _goldLight),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            b['siteName'] ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 7, height: 7, decoration: BoxDecoration(color: sc, shape: BoxShape.circle)),
                    const SizedBox(width: 5),
                    Text(status, style: TextStyle(color: sc, fontSize: 10.5, fontWeight: FontWeight.w800)),
                  ]),
                ),
              ],
            ),
          ),

          // ── Body ──
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  _chip(Icons.confirmation_number_outlined, b['bookingNo'] ?? ''),
                  const SizedBox(width: 8),
                  _chip(Icons.calendar_today_rounded, b['date'] ?? ''),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  const Text('Payment Progress',
                      style: TextStyle(color: _slate, fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Text('${(pct * 100).toStringAsFixed(0)}% paid',
                      style: const TextStyle(color: _maroon, fontSize: 11.5, fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 6),
                LayoutBuilder(builder: (context, c) {
                  return Stack(children: [
                    Container(
                      height: 8,
                      decoration: BoxDecoration(color: const Color(0xFFF3EDE6), borderRadius: BorderRadius.circular(8)),
                    ),
                    Container(
                      height: 8,
                      width: c.maxWidth * pct,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [_gold, _maroon]),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ]);
                }),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: _money('Total Cost', _inr(total), _ink)),
                  Container(width: 1, height: 32, color: const Color(0xFFEDE4E2)),
                  Expanded(child: _money('Paid', _inr(paid), const Color(0xFF2F7D52))),
                  Container(width: 1, height: 32, color: const Color(0xFFEDE4E2)),
                  Expanded(child: _money('Balance', _inr(balance), _maroon)),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String text) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF6F0),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _gold.withValues(alpha: 0.3)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 12, color: _maroon),
          const SizedBox(width: 5),
          Flexible(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _ink, fontSize: 11, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
    );
  }

  Widget _money(String label, String value, Color color) {
    return Column(children: [
      Text(label, style: const TextStyle(color: _slate, fontSize: 10.5, fontWeight: FontWeight.w600)),
      const SizedBox(height: 3),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(value, style: TextStyle(color: color, fontSize: 13.5, fontWeight: FontWeight.w900)),
      ),
    ]);
  }
}


class _CustomerStatCard extends StatelessWidget {
  const _CustomerStatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.gradientColors,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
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
    required this.onBellTap,
    required this.onAvatarTap,
    required this.fallbackInitials,
    this.notificationCount = 3,
  });

  final String fallbackInitials;

  final String portalLabel;

  /// null = Dashboard (shows role badge). Other tabs = page name (e.g. 'Properties').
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
                                  child: FutureBuilder<List<String?>>(
                                    future: Future.wait([SessionStorage.getUserName(), SessionStorage.getUserId()]),
                                    builder: (context, snapshot) {
                                      final name = (snapshot.data?[0] ?? '').trim();
                                      final id = (snapshot.data?[1] ?? '').trim();
                                      final words = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
                                      final text = words.length >= 2
                                          ? '${words[0][0]}${words[1][0]}'.toUpperCase()
                                          : words.length == 1
                                          ? words[0].substring(0, words[0].length >= 2 ? 2 : 1).toUpperCase()
                                          : id.isNotEmpty
                                          ? id.substring(0, id.length >= 2 ? 2 : 1).toUpperCase()
                                          : fallbackInitials;
                                      return Text(text,
                                          style: const TextStyle(
                                              color: Color(0xFFF3E3B5), fontWeight: FontWeight.w900, fontSize: 12));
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


// ════════════════════════════════════════════════════════════════════
//  PREMIUM BOTTOM NAV BAR (sliding gold indicator)
// ════════════════════════════════════════════════════════════════════

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final VoidCallback onTap;
  const _NavItemData(this.icon, this.activeIcon, this.label, this.onTap);
}

class _PremiumBottomNavBar extends StatelessWidget {
  const _PremiumBottomNavBar({required this.currentIndex, required this.items});

  final int currentIndex;
  final List<_NavItemData> items;

  static const _deepMaroon = Color(0xFF3A0A10);
  static const _maroon = Color(0xFF6B0F1A);
  static const _gold = Color(0xFFC9A24A);
  static const _goldLight = Color(0xFFF3E3B5);

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      color: Colors.transparent,
      padding: EdgeInsets.only(bottom: bottomPadding > 0 ? bottomPadding * 0.4 : 6),
      child: Container(
        height: 72,
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            colors: [Color(0xFF4A0E14), _deepMaroon, Color(0xFF2A060A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: _gold.withValues(alpha: 0.28), width: 1),
          boxShadow: [
            BoxShadow(color: _deepMaroon.withValues(alpha: 0.45), blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth / items.length;
            final sel = currentIndex.clamp(0, items.length - 1);
            return Stack(
              children: [
                // Top gold shine
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 1.2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        _gold.withValues(alpha: 0),
                        _gold.withValues(alpha: 0.7),
                        _gold.withValues(alpha: 0),
                      ]),
                    ),
                  ),
                ),

                // Sliding pill indicator
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  left: w * sel + 6,
                  top: 7,
                  bottom: 7,
                  width: w - 12,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF8B1A24), _maroon],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      border: Border.all(color: _gold.withValues(alpha: 0.45)),
                      boxShadow: [
                        BoxShadow(color: _maroon.withValues(alpha: 0.6), blurRadius: 12, offset: const Offset(0, 3)),
                      ],
                    ),
                  ),
                ),

                // Gold dot above the active item
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  left: w * sel + w / 2 - 9,
                  top: 3,
                  child: Container(
                    width: 18,
                    height: 3,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [_gold, _goldLight]),
                      borderRadius: BorderRadius.circular(3),
                      boxShadow: [BoxShadow(color: _gold.withValues(alpha: 0.8), blurRadius: 6)],
                    ),
                  ),
                ),

                // Items
                Row(
                  children: List.generate(items.length, (i) {
                    final it = items[i];
                    final active = i == sel;
                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        splashColor: _gold.withValues(alpha: 0.15),
                        highlightColor: Colors.transparent,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          it.onTap();
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              scale: active ? 1.12 : 1,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutBack,
                              child: active
                                  ? ShaderMask(
                                shaderCallback: (r) => const LinearGradient(
                                  colors: [_goldLight, _gold],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ).createShader(r),
                                child: Icon(it.activeIcon, color: Colors.white, size: 23),
                              )
                                  : Icon(it.icon, color: Colors.white.withValues(alpha: 0.6), size: 22),
                            ),
                            const SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                it.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                                  color: active ? _goldLight : Colors.white.withValues(alpha: 0.6),
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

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