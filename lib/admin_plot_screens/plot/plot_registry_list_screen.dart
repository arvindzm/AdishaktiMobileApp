import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_plot_models/plot_registry_model.dart';
import '../../admin_plot_services/plot_registry_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class PlotRegistryListScreen extends StatefulWidget {
  const PlotRegistryListScreen({super.key});

  @override
  State<PlotRegistryListScreen> createState() => _PlotRegistryListScreenState();
}

class _PlotRegistryListScreenState extends State<PlotRegistryListScreen> {
  final int _currentNavIndex = 1;
  final _searchCtrl = TextEditingController();

  bool _isLoading = false;
  List<PlotRegistryRecord> _items = [];

  @override
  void initState() {
    super.initState();
    _loadRegistryList();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRegistryList() async {
    setState(() => _isLoading = true);
    final list = await PlotRegistryService.fetchRegistryList(query: _searchCtrl.text.trim());
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _items = list;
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
                'Plot Registry List',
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
            const Text('Registered Plots Directory', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
            const SizedBox(height: 4),
            const Text('Inspect registered plots, stamp duty payments, and registry office authorizations', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 16),

            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      decoration: const InputDecoration(labelText: 'Search Registry ID / Plot Number', hintText: 'e.g. REG-2025-101 / Plot #102', prefixIcon: Icon(Icons.search, color: AppColors.maroon)),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      onPressed: _loadRegistryList,
                      icon: const Icon(Icons.search, size: 18),
                      label: const Text('Search Registry', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.list_alt, color: Colors.white, size: 20), SizedBox(width: 8), Text('Registered Plots List', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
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
                                DataColumn(label: Text('Registry ID', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Plot Info', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Customer Name', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Registry Date', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Stamp Duty (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                              ],
                              rows: _items.map((item) => DataRow(cells: [
                                DataCell(Text(item.registryId, style: const TextStyle(fontWeight: FontWeight.bold))),
                                DataCell(Text('${item.projectName} - ${item.plotNumber}')),
                                DataCell(Text(item.customerName, style: const TextStyle(fontWeight: FontWeight.bold))),
                                DataCell(Text(item.registryDate)),
                                DataCell(Text('₹ ${item.registryAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold))),
                                DataCell(Text('₹ ${item.stampDutyAmount.toStringAsFixed(0)}')),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(8)),
                                    child: Text(item.status, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF15803D))),
                                  ),
                                ),
                              ])).toList(),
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
