import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_reports_models/reports_model.dart';
import '../../admin_reports_services/reports_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class ChequeBounceReportScreen extends StatefulWidget {
  const ChequeBounceReportScreen({super.key});

  @override
  State<ChequeBounceReportScreen> createState() => _ChequeBounceReportScreenState();
}

class _ChequeBounceReportScreenState extends State<ChequeBounceReportScreen> {
  final _plotNoCtrl = TextEditingController();
  bool _isLoading = false;
  List<ChequeBounceItem> _items = [];

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  @override
  void dispose() {
    _plotNoCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadReport() async {
    setState(() => _isLoading = true);
    final list = await ReportsService.fetchChequeBounceReport(plotNo: _plotNoCtrl.text.trim());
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
              child: Text('Bounce Cheque Records', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text), overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [IconButton(icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26), onPressed: () => context.go('/notifications')), const SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('Bounce Cheque Records', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
            const SizedBox(height: 4),
            const Text('Inspect dishonored cheque transactions, bank reasons, and bounce penalty status', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 16),

            // Search Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppColors.maroon, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.history_toggle_off_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Filter Bounced Cheques', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _plotNoCtrl,
                          decoration: const InputDecoration(labelText: 'Plot Number / Customer ID', hintText: 'e.g. Plot #204 / CUST-1002', prefixIcon: Icon(Icons.search, color: AppColors.maroon)),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          onPressed: _loadReport,
                          icon: const Icon(Icons.search, size: 18),
                          label: const Text('Get Report', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Results Table
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.list_alt, color: Colors.white, size: 20), SizedBox(width: 8), Text('Bounced Cheque List', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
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
                                DataColumn(label: Text('Sr No.', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Plot Holder', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Associate', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Property Details', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Receipt No.', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Cheque Date', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Bank Details', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Amount', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                              ],
                              rows: _items.map((item) => DataRow(cells: [
                                DataCell(Text(item.srNo)),
                                DataCell(Text(item.plotHolder, style: const TextStyle(fontWeight: FontWeight.bold))),
                                DataCell(Text(item.associate)),
                                DataCell(Text(item.propertyDetails)),
                                DataCell(Text(item.receiptNo)),
                                DataCell(Text(item.chequeDate)),
                                DataCell(Text(item.bankDetails)),
                                DataCell(Text('₹ ${item.amount.toStringAsFixed(0)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(8)),
                                    child: Text(item.status, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.red)),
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
    );
  }
}
