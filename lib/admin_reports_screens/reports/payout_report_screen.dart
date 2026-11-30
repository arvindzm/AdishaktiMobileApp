import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_reports_models/reports_model.dart';
import '../../admin_reports_services/reports_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class PayoutReportScreen extends StatefulWidget {
  const PayoutReportScreen({super.key});

  @override
  State<PayoutReportScreen> createState() => _PayoutReportScreenState();
}

class _PayoutReportScreenState extends State<PayoutReportScreen> {
  final int _currentNavIndex = 2; // Booking/Reports tab

  final _payoutNoCtrl = TextEditingController();
  final _quickFilterCtrl = TextEditingController();

  DateTime? _fromDate;
  DateTime? _toDate;

  bool _isLoading = false;
  List<PayoutReportItem> _items = [];

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  @override
  void dispose() {
    _payoutNoCtrl.dispose();
    _quickFilterCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadReport() async {
    setState(() => _isLoading = true);
    final list = await ReportsService.fetchPayoutReport(
      payoutNo: _payoutNoCtrl.text.trim(),
      fromDate: _fromDate,
      toDate: _toDate,
    );
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _items = list;
    });
  }

  void _exportAction(String type) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Payout Report exported as $type successfully!'), backgroundColor: AppColors.maroon),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _quickFilterCtrl.text.toLowerCase();
    final filtered = _items.where((i) =>
      i.loginId.toLowerCase().contains(query) ||
      i.firstName.toLowerCase().contains(query) ||
      i.payoutNo.toLowerCase().contains(query)
    ).toList();

    return Scaffold(
      drawer: const AdminDrawer(),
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
              height: 40,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.home_work_rounded,
                color: AppColors.maroon,
                size: 28,
              ),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Payout Report',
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
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26),
            onPressed: () => context.go('/notifications'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'Payout Report',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              'Inspect associate payout breakdown, closing dates, gross amounts, and TDS deductions',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 16),

            // Search Filters Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(
                      color: AppColors.maroon,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.tune_rounded, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Payout Search Parameters',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _payoutNoCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Payout Number',
                            hintText: 'e.g. PO-2025-01',
                            prefixIcon: Icon(Icons.summarize_outlined, color: AppColors.maroon),
                          ),
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 46),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: () {
                                  _payoutNoCtrl.clear();
                                  _loadReport();
                                },
                                icon: const Icon(Icons.refresh),
                                label: const Text('Reset'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.maroon,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 46),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: _loadReport,
                                icon: const Icon(Icons.search, size: 18),
                                label: const Text('Search Report', style: TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Export Controls & Table Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.list_alt, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Payout Statement Directory',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _quickFilterCtrl,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  hintText: 'Search in results...',
                                  prefixIcon: const Icon(Icons.search, size: 18, color: AppColors.maroon),
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFC),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            IconButton(icon: const Icon(Icons.copy_outlined, color: AppColors.maroon), onPressed: () => _exportAction('Copy')),
                            IconButton(icon: const Icon(Icons.table_chart_outlined, color: AppColors.maroon), onPressed: () => _exportAction('CSV')),
                            IconButton(icon: const Icon(Icons.print_outlined, color: AppColors.maroon), onPressed: () => _exportAction('Print')),
                          ],
                        ),
                        const SizedBox(height: 14),

                        if (_isLoading)
                          const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
                        else if (filtered.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(28),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(16)),
                            child: const Column(
                              children: [
                                Icon(Icons.bar_chart_outlined, size: 48, color: AppColors.muted),
                                SizedBox(height: 8),
                                Text('No payout records match your search criteria.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          )
                        else
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              headingRowColor: WidgetStateProperty.all(const Color(0xFFFFF9EE)),
                              columnSpacing: 16,
                              columns: const [
                                DataColumn(label: Text('Sr No.', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Login ID', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('First Name', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Payout No.', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Closing Date', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Direct Income', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Diff. Income', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Gross Amount', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('TDS Amount', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Net Amount', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                              ],
                              rows: filtered.map((item) => DataRow(cells: [
                                DataCell(Text(item.srNo)),
                                DataCell(Text(item.loginId, style: const TextStyle(fontWeight: FontWeight.bold))),
                                DataCell(Text(item.firstName, style: const TextStyle(fontWeight: FontWeight.bold))),
                                DataCell(Text(item.payoutNo)),
                                DataCell(Text(item.closingDate)),
                                DataCell(Text('₹ ${item.directIncome.toStringAsFixed(0)}')),
                                DataCell(Text('₹ ${item.differenceIncome.toStringAsFixed(0)}')),
                                DataCell(Text('₹ ${item.grossAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold))),
                                DataCell(Text('₹ ${item.tdsAmount.toStringAsFixed(0)}', style: const TextStyle(color: Colors.red))),
                                DataCell(Text('₹ ${item.netAmount.toStringAsFixed(0)}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
                              ])).toList(),
                            ),
                          ),
                      ],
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
