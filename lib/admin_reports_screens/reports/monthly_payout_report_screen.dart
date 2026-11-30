import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_reports_models/reports_model.dart';
import '../../admin_reports_services/reports_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class MonthlyPayoutReportScreen extends StatefulWidget {
  const MonthlyPayoutReportScreen({super.key});

  @override
  State<MonthlyPayoutReportScreen> createState() => _MonthlyPayoutReportScreenState();
}

class _MonthlyPayoutReportScreenState extends State<MonthlyPayoutReportScreen> {
  final _associateIdCtrl = TextEditingController();
  bool _isLoading = false;
  List<MonthlyPayoutItem> _items = [];

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  @override
  void dispose() {
    _associateIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadReport() async {
    setState(() => _isLoading = true);
    final list = await ReportsService.fetchMonthlyPayoutReport(associateId: _associateIdCtrl.text.trim());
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
              child: Text('Monthly Payout Report', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text), overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [IconButton(icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26), onPressed: () => context.go('/notifications')), const SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('Monthly Payout Report', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
            const SizedBox(height: 4),
            const Text('Inspect monthly closing direct income, difference income, processing charges, TDS, and net payouts', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 16),

            // Search Filters
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppColors.maroon, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.calendar_month_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Filter Monthly Payouts', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _associateIdCtrl,
                          decoration: const InputDecoration(labelText: 'Associate Login ID (Optional)', hintText: 'e.g. AS-10201', prefixIcon: Icon(Icons.badge_outlined, color: AppColors.maroon)),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          onPressed: _loadReport,
                          icon: const Icon(Icons.search, size: 18),
                          label: const Text('Fetch Report', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ],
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
                    child: const Row(children: [Icon(Icons.list_alt, color: Colors.white, size: 20), SizedBox(width: 8), Text('Monthly Payout Breakdown', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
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
                                DataColumn(label: Text('Login ID', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Name', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Rate %', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Direct Inc.', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Diff Inc.', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Gross Inc.', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Processing', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('TDS', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Net Income', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                              ],
                              rows: _items.map((item) => DataRow(cells: [
                                DataCell(Text(item.loginId, style: const TextStyle(fontWeight: FontWeight.bold))),
                                DataCell(Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold))),
                                DataCell(Text('${item.percentage}%')),
                                DataCell(Text('₹ ${item.directIncome.toStringAsFixed(0)}')),
                                DataCell(Text('₹ ${item.differenceIncome.toStringAsFixed(0)}')),
                                DataCell(Text('₹ ${item.grossIncome.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold))),
                                DataCell(Text('₹ ${item.processingFee.toStringAsFixed(0)}')),
                                DataCell(Text('₹ ${item.tds.toStringAsFixed(0)}', style: const TextStyle(color: Colors.red))),
                                DataCell(Text('₹ ${item.netIncome.toStringAsFixed(0)}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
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
    );
  }
}
