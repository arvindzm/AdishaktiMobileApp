import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_assets.dart';
import '../../core/storage/session_storage.dart';
import '../../core/theme/app_theme.dart';

class ModernDashboardView extends StatefulWidget {
  const ModernDashboardView({
    super.key,
    required this.drawer,
  });

  final Widget drawer;

  @override
  State<ModernDashboardView> createState() => _ModernDashboardViewState();
}

class _ModernDashboardViewState extends State<ModernDashboardView> {
  int _currentNavIndex = 0;
  String _selectedChartFilter = 'This Week';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: widget.drawer,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: Builder(
          builder: (builderContext) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.text, size: 28),
            onPressed: () => Scaffold.of(builderContext).openDrawer(),
          ),
        ),
        title: Row(
          children: [
            Image.asset(
              AppAssets.logo,
              height: 44,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.home_work_rounded,
                color: AppColors.maroon,
                size: 32,
              ),
            ),
          ],
        ),
        actions: [
          Stack(
            alignment: Alignment.topRight,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26),
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('No new notifications.')),
                ),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFFB4232C),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.deepMaroon,
                  child: FutureBuilder<String?>(
                    future: SessionStorage.getUserId(),
                    builder: (context, snapshot) {
                      final text = (snapshot.data != null && snapshot.data!.isNotEmpty)
                          ? snapshot.data!.substring(0, snapshot.data!.length >= 2 ? 2 : 1).toUpperCase()
                          : 'AY';
                      return Text(
                        text,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2F7D52),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            // Welcome Header & Banner with House Art Background Accent
            Stack(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Welcome Back,',
                            style: TextStyle(fontSize: 13, color: AppColors.muted, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          FutureBuilder<String?>(
                            future: SessionStorage.getUserId(),
                            builder: (context, snapshot) {
                              final name = (snapshot.data != null && snapshot.data!.trim().isNotEmpty)
                                  ? snapshot.data!
                                  : 'Aviral Yadav';
                              return Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.text,
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 4),
                          FutureBuilder<String?>(
                            future: SessionStorage.getRole(),
                            builder: (context, snapshot) {
                              final role = snapshot.data ?? 'Associate';
                              return Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF1E4C4),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: AppColors.gold, width: 1),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.workspace_premium, color: AppColors.maroon, size: 14),
                                        const SizedBox(width: 4),
                                        Text(
                                          role,
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.maroon),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'ID: AS-10294',
                                    style: TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),

            // 4 Pastel Metric Cards (2x2 Grid with Chevron Arrow & Trend Chart Icons)
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth > 650 ? 4 : 2;
                return GridView.count(
                  crossAxisCount: columns,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: constraints.maxWidth > 650 ? 1.6 : 1.35,
                  children: [
                    _metricCard(
                      value: '120',
                      title: 'Total Properties',
                      growth: '+12%',
                      icon: Icons.home_rounded,
                      iconColor: AppColors.maroon,
                      iconBg: const Color(0xFFF3E3B5),
                      cardBg: const Color(0xFFFFF8EE),
                      onTap: () => context.go('/admin/plots'),
                    ),
                    _metricCard(
                      value: '180',
                      title: 'Total Clients',
                      growth: '+8%',
                      icon: Icons.people_rounded,
                      iconColor: const Color(0xFF3F5E78),
                      iconBg: const Color(0xFFE6ECF2),
                      cardBg: const Color(0xFFFBF3E4),
                      onTap: () => context.go('/admin/customers'),
                    ),
                    _metricCard(
                      value: '85',
                      title: 'Total Bookings',
                      growth: '+18%',
                      icon: Icons.article_rounded,
                      iconColor: const Color(0xFF2F7D52),
                      iconBg: const Color(0xFFE6F2EA),
                      cardBg: const Color(0xFFE6F2EA),
                      onTap: () => context.go('/module/Reports'),
                    ),
                    _metricCard(
                      value: '2.4 Cr',
                      title: 'Total Revenue',
                      growth: '+22%',
                      icon: Icons.currency_rupee,
                      iconColor: const Color(0xFF2F7D52),
                      iconBg: const Color(0xFFE6F2EA),
                      cardBg: const Color(0xFFEEF6F0),
                      onTap: () => context.go('/module/Accounts'),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 22),

            // Sales Overview Line/Area Chart Section (Maroon Card Background)
            Card(
              elevation: 4,
              shadowColor: AppColors.maroon.withValues(alpha: 0.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              color: const Color(0xFF6B1717),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.analytics_rounded, color: Colors.white, size: 22),
                            SizedBox(width: 8),
                            Text(
                              'Sales Overview',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                            ),
                          ],
                        ),
                        DropdownButtonHideUnderline(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: DropdownButton<String>(
                              value: _selectedChartFilter,
                              isDense: true,
                              dropdownColor: const Color(0xFF551414),
                              style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold),
                              icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 18),
                              items: const [
                                DropdownMenuItem(value: 'This Week', child: Text('This Week', style: TextStyle(color: Colors.white))),
                                DropdownMenuItem(value: 'This Month', child: Text('This Month', style: TextStyle(color: Colors.white))),
                                DropdownMenuItem(value: 'All Time', child: Text('All Time', style: TextStyle(color: Colors.white))),
                              ],
                              onChanged: (val) {
                                if (val != null) setState(() => _selectedChartFilter = val);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Curved Line Area Chart with Gold Tooltip Badge
                    SizedBox(
                      height: 180,
                      child: Stack(
                        children: [
                          // Tooltip Badge over Thursday (Node 4)
                          Positioned(
                            top: 8,
                            left: 175,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1E4C4),
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.3),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: const Text(
                                '15,000',
                                style: TextStyle(
                                  color: AppColors.deepMaroon,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          CustomPaint(
                            size: const Size(double.infinity, 180),
                            painter: _LineAreaChartPainter(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Property Status & Client Source Donut Charts Section
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 650;
                return isWide
                    ? Row(
                        children: [
                          Expanded(
                            child: _statusChartCard(
                              'Property Status',
                              '120 Total',
                              Icons.business_outlined,
                              [
                                _LegendItem('Available', '60', const Color(0xFFC9A24A)),
                                _LegendItem('Sold', '35', AppColors.maroon),
                                _LegendItem('Booked', '15', const Color(0xFFB7832F)),
                                _LegendItem('Under Review', '10', Colors.grey),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _statusChartCard(
                              'Client Source',
                              '180 Total',
                              Icons.adjust_rounded,
                              [
                                _LegendItem('Walk-in', '80', const Color(0xFFC9A24A)),
                                _LegendItem('Online', '50', AppColors.maroon),
                                _LegendItem('Reference', '30', const Color(0xFF3F5E78)),
                                _LegendItem('Other', '20', const Color(0xFF7A4A7E)),
                              ],
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          _statusChartCard(
                            'Property Status',
                            '120 Total',
                            Icons.business_outlined,
                            [
                              _LegendItem('Available', '60', const Color(0xFFC9A24A)),
                              _LegendItem('Sold', '35', AppColors.maroon),
                              _LegendItem('Booked', '15', const Color(0xFFB7832F)),
                              _LegendItem('Under Review', '10', Colors.grey),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _statusChartCard(
                            'Client Source',
                            '180 Total',
                            Icons.adjust_rounded,
                            [
                              _LegendItem('Walk-in', '80', const Color(0xFFC9A24A)),
                              _LegendItem('Online', '50', AppColors.maroon),
                              _LegendItem('Reference', '30', const Color(0xFF3F5E78)),
                              _LegendItem('Other', '20', const Color(0xFF7A4A7E)),
                            ],
                          ),
                        ],
                      );
              },
            ),
            const SizedBox(height: 16),

            // Top Property Type & Revenue Trend Extra Charts Row
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 650;
                return isWide
                    ? Row(
                        children: [
                          Expanded(child: _topPropertyTypeCard()),
                          const SizedBox(width: 12),
                          Expanded(child: _revenueTrendCard()),
                        ],
                      )
                    : Column(
                        children: [
                          _topPropertyTypeCard(),
                          const SizedBox(height: 12),
                          _revenueTrendCard(),
                        ],
                      );
              },
            ),
          ],
        ),
      ),

      // Custom Floating Bottom Navigation Framework (4 Bold Buttons)
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  Widget _metricCard({
    required String value,
    required String title,
    required String growth,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required Color cardBg,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: iconBg,
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.muted, size: 18),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.text,
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.north_east_rounded, color: Color(0xFF2F7D52), size: 12),
                      const SizedBox(width: 2),
                      Text(
                        growth,
                        style: const TextStyle(
                          color: Color(0xFF2F7D52),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Icon(Icons.bar_chart_rounded, color: Color(0xFF2F7D52), size: 14),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChartCard(String title, String totalLabel, IconData icon, List<_LegendItem> legends) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: AppColors.maroon),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                ),
                const Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.muted),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                // Custom Donut Ring
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 80,
                      height: 80,
                      child: CircularProgressIndicator(
                        value: 0.85,
                        strokeWidth: 12,
                        backgroundColor: Colors.grey.shade200,
                        color: AppColors.maroon,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          totalLabel.split(' ')[0],
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                        ),
                        const Text('Total', style: TextStyle(fontSize: 9, color: AppColors.muted)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: legends
                        .map((l) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2.5),
                              child: Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(color: l.color, shape: BoxShape.circle),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      l.label,
                                      style: const TextStyle(fontSize: 11, color: AppColors.muted),
                                    ),
                                  ),
                                  Text(
                                    l.count,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ))
                        .toList(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _topPropertyTypeCard() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.location_city_rounded, size: 18, color: AppColors.maroon),
                SizedBox(width: 6),
                Expanded(child: Text('Top Property Type', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.maroon))),
                Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.muted),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _barItem('50', 'Residential', 70, AppColors.maroon),
                _barItem('30', 'Commercial', 45, const Color(0xFFC9A24A)),
                _barItem('25', 'Plots', 38, const Color(0xFF3F5E78)),
                _barItem('15', 'Others', 24, const Color(0xFF7A4A7E)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _barItem(String value, String label, double height, Color color) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Container(
          width: 22,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 9.5, color: AppColors.muted, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _revenueTrendCard() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.show_chart_rounded, size: 18, color: AppColors.maroon),
                SizedBox(width: 6),
                Expanded(child: Text('Revenue Trend', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.maroon))),
                Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.muted),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.analytics_rounded, color: Color(0xFF2F7D52), size: 36),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.north_east, color: Color(0xFF2F7D52), size: 16),
                        const SizedBox(width: 4),
                        const Text(
                          '+22%',
                          style: TextStyle(color: Color(0xFF2F7D52), fontWeight: FontWeight.w900, fontSize: 16),
                        ),
                        const SizedBox(width: 4),
                        Text('This Month', style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F2EA),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total Revenue:', style: TextStyle(fontSize: 12, color: Color(0xFF2F7D52), fontWeight: FontWeight.w600)),
                  Text('₹ 2,40,000', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF2F7D52))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return Container(
      height: 68,
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF4D0C0C),
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4D0C0C).withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(context, 0, Icons.home_filled, 'Dashboard', () {
            setState(() => _currentNavIndex = 0);
          }),
          _navItem(context, 1, Icons.apartment_rounded, 'Properties', () {
            setState(() => _currentNavIndex = 1);
            context.go('/admin/plots');
          }),
          _navItem(context, 2, Icons.people_outline_rounded, 'Clients', () {
            setState(() => _currentNavIndex = 2);
            context.go('/admin/customers');
          }),
          _navItem(context, 3, Icons.assessment_outlined, 'Reports', () {
            setState(() => _currentNavIndex = 3);
            context.go('/module/Reports');
          }),
        ],
      ),
    );
  }

  Widget _navItem(
    BuildContext context,
    int index,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    final isSelected = _currentNavIndex == index;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.maroon : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? AppColors.gold : Colors.white70, size: 20),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendItem {
  final String label;
  final String count;
  final Color color;

  _LegendItem(this.label, this.count, this.color);
}

class _LineAreaChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 1;

    // Draw horizontal grid lines
    for (int i = 0; i < 5; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final points = [
      Offset(size.width * 0.05, size.height * 0.82), // Sun
      Offset(size.width * 0.20, size.height * 0.55), // Mon
      Offset(size.width * 0.35, size.height * 0.70), // Tue
      Offset(size.width * 0.50, size.height * 0.48), // Wed
      Offset(size.width * 0.65, size.height * 0.22), // Thu (Peak)
      Offset(size.width * 0.80, size.height * 0.42), // Fri
      Offset(size.width * 0.95, size.height * 0.32), // Sat
    ];

    final path = Path()..moveTo(points[0].dx, points[0].dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      final controlPoint1 = Offset(p1.dx + (p2.dx - p1.dx) / 2, p1.dy);
      final controlPoint2 = Offset(p1.dx + (p2.dx - p1.dx) / 2, p2.dy);
      path.cubicTo(controlPoint1.dx, controlPoint1.dy, controlPoint2.dx, controlPoint2.dy, p2.dx, p2.dy);
    }

    // Fill area below spline
    final fillPath = Path.from(path)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFF1E4C4).withValues(alpha: 0.35),
          const Color(0xFFF1E4C4).withValues(alpha: 0.02),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    // Golden spline line
    final linePaint = Paint()
      ..color = const Color(0xFFF1E4C4)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, linePaint);

    // Draw glowing node circles
    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      canvas.drawCircle(
        p,
        5,
        Paint()..color = const Color(0xFFF1E4C4),
      );
      canvas.drawCircle(
        p,
        8,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
