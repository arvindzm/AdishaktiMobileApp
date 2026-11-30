import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_plot_models/plot_model.dart';
import '../../admin_plot_services/plot_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class PlotStatusScreen extends StatefulWidget {
  const PlotStatusScreen({super.key});

  @override
  State<PlotStatusScreen> createState() => _PlotStatusScreenState();
}

class _PlotStatusScreenState extends State<PlotStatusScreen> {
  final int _currentNavIndex = 1;
  final _searchCtrl = TextEditingController();

  bool _isLoading = false;
  List<PlotItem> _plots = [];

  @override
  void initState() {
    super.initState();
    _loadPlotStatus();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPlotStatus() async {
    setState(() => _isLoading = true);
    final list = await PlotService.fetchPlotStatusList(query: _searchCtrl.text.trim());
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _plots = list;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: Builder(builder: (ctx) => IconButton(icon: const Icon(Icons.menu_rounded, color: AppColors.text, size: 28), onPressed: () => Scaffold.of(ctx).openDrawer())),
        title: Row(
          children: [
            Image.asset(AppAssets.logo, height: 40, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.home_work_rounded, color: AppColors.maroon, size: 28)),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Plot Status Directory',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [IconButton(icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26), onPressed: () => context.go('/notifications')), const SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('Plot Inventory Status', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
            const SizedBox(height: 4),
            const Text('Real-time plot availability, booking status, dimensions, PLC charges, and net pricing', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 16),

            // Filter Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      decoration: const InputDecoration(labelText: 'Search Plot Number / Site Name', hintText: 'e.g. Plot #101 / Green Valley', prefixIcon: Icon(Icons.search, color: AppColors.maroon)),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      onPressed: _loadPlotStatus,
                      icon: const Icon(Icons.search_rounded, size: 18),
                      label: const Text('Search Plots', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Table Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.grid_view_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Plot Inventory List', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: _isLoading
                        ? const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              headingRowColor: WidgetStateProperty.all(const Color(0xFFFFF9EE)),
                              columnSpacing: 16,
                              columns: const [
                                DataColumn(label: Text('Plot No.', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Site / Sector / Block', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Area (Sq.ft)', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Rate (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Net Amount', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                              ],
                              rows: _plots.map((p) {
                                final isAvail = p.status == 'Available';
                                final isBooked = p.status == 'Booked';
                                final color = isAvail
                                    ? Colors.green
                                    : isBooked
                                        ? AppColors.maroon
                                        : Colors.orange.shade800;
                                final bg = isAvail
                                    ? const Color(0xFFDCFCE7)
                                    : isBooked
                                        ? const Color(0xFFFEE2E2)
                                        : const Color(0xFFFFF3DC);

                                return DataRow(cells: [
                                  DataCell(Text(p.plotNumber, style: const TextStyle(fontWeight: FontWeight.bold))),
                                  DataCell(Text('${p.siteName} - ${p.sectorName} (${p.blockName})')),
                                  DataCell(Text('${p.areaSqFt.toStringAsFixed(0)} Sq.ft.')),
                                  DataCell(Text('₹ ${p.ratePerSqFt.toStringAsFixed(0)}')),
                                  DataCell(Text('₹ ${p.netPlotAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold))),
                                  DataCell(
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
                                      child: Text(p.status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
                                    ),
                                  ),
                                ]);
                              }).toList(),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}
