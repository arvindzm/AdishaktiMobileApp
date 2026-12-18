import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/payout_model.dart';
import '../../common/associate_api.dart';
import '../services/payout_service.dart';
import '../widgets/payout_empty_state.dart';
import '../widgets/payout_filter_section.dart';
import '../widgets/payout_summary_card.dart';

class PayoutReportScreen extends StatefulWidget {
  const PayoutReportScreen({super.key});

  @override
  State<PayoutReportScreen> createState() => _PayoutReportScreenState();
}

class _PayoutReportScreenState extends State<PayoutReportScreen> {
  List<PayoutReportItem> _allReports = [];
  List<PayoutReportItem> _filteredReports = [];
  bool _isLoading = true;

  double _sum(String Function(PayoutReportItem r) f) => _filteredReports.fold<double>(
      0, (t, r) => t + (double.tryParse(f(r).replaceAll(RegExp(r'[^0-9.\-]'), '')) ?? 0));

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  void _loadReports() async {
    setState(() => _isLoading = true);
    final list = await PayoutService.fetchPayoutReports();
    if (!mounted) return;
    setState(() {
      _allReports = list;
      _filteredReports = List.from(list);
      _isLoading = false;
    });
  }

  void _handleSearch({
    required String query,
    required DateTime? fromDate,
    required DateTime? toDate,
  }) {
    final q = query.toLowerCase();
    setState(() {
      _filteredReports = _allReports.where((item) {
        final matchesQuery = q.isEmpty ||
            item.payoutNo.toLowerCase().contains(q) ||
            item.loginId.toLowerCase().contains(q);
        return matchesQuery;
      }).toList();
    });
  }

  void _handleReset() {
    setState(() {
      _filteredReports = List.from(_allReports);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(color: AppColors.maroon),
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Card
          Card(
            elevation: 3,
            shadowColor: AppColors.maroon.withValues(alpha: 0.10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.line),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.all(Radius.circular(12))),
                              child: SizedBox(width: 40, height: 40, child: Icon(Icons.summarize_outlined, color: AppColors.goldLight, size: 20)),
                            ),
                            SizedBox(width: 4),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Monthly Payout Summary Report',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Detailed breakdown of monthly direct, level, team, gross income, TDS & admin fees.',
                          style: TextStyle(color: AppColors.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.maroon,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_filteredReports.length} Statements',
                      style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Payout Summary Cards Row
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 700 ? 4 : 2;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: constraints.maxWidth > 700 ? 1.5 : 1.3,
                children: [
                  PayoutSummaryCard(
                    title: 'Gross Commission',
                    subtitle: 'Total Earned',
                    amount: AssociateApi.rupees(_sum((r) => r.grossAmount)),
                    gradientColors: const [Color(0xFF3A0A10), Color(0xFF6B0F1A)],
                    icon: Icons.monetization_on_outlined,
                    badgeText: 'GROSS',
                  ),
                  PayoutSummaryCard(
                    title: 'Admin Charge',
                    subtitle: 'Platform Fee',
                    amount: AssociateApi.rupees(_sum((r) => r.adminCharges)),
                    gradientColors: const [Color(0xFF8B1A2B), Color(0xFF8B1A2B)],
                    icon: Icons.admin_panel_settings_outlined,
                    badgeText: 'DEDUCTION',
                  ),
                  PayoutSummaryCard(
                    title: 'TDS Deduction',
                    subtitle: 'Government Tax',
                    amount: AssociateApi.rupees(_sum((r) => r.tdsAmount)),
                    gradientColors: const [Color(0xFF5E4E4A), Color(0xFF2B1D1F)],
                    icon: Icons.receipt_long_outlined,
                    badgeText: 'TAX',
                  ),
                  PayoutSummaryCard(
                    title: 'Net Payable Amount',
                    subtitle: 'Final Wallet Credit',
                    amount: AssociateApi.rupees(_sum((r) => r.netPayable)),
                    gradientColors: const [Color(0xFFB7832F), Color(0xFFB7832F)],
                    icon: Icons.account_balance_wallet_outlined,
                    badgeText: 'NET',
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // Filter Section with Search, Excel Export & Print Buttons
          PayoutFilterSection(
            showPayoutNo: true,
            showExportPrint: true,
            onSearch: _handleSearch,
            onReset: _handleReset,
          ),
          const SizedBox(height: 16),

          // Wide Payout Breakdown Table with Horizontal Scroll
          if (_filteredReports.isEmpty)
            const PayoutEmptyState(
              title: 'No Payout Reports Found',
              subtitle: 'No payout statements match the entered search or date filters.',
              icon: Icons.summarize_outlined,
            )
          else
            Card(
              elevation: 3,
              shadowColor: AppColors.maroon.withValues(alpha: 0.10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.line),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(const Color(0xFF3A0A10)),
                    headingTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                    dataTextStyle: const TextStyle(fontSize: 12.5, color: AppColors.text, fontWeight: FontWeight.w600),
                    columnSpacing: 20,
                    columns: const [
                      DataColumn(label: Text('#', style: TextStyle(color: Color(0xFFC9A24A)))),
                      DataColumn(label: Text('Payout No', style: TextStyle(color: Color(0xFFC9A24A)))),
                      DataColumn(label: Text('Associate ID')),
                      DataColumn(label: Text('Name')),
                      DataColumn(label: Text('Closing Date')),
                      DataColumn(label: Text('Direct Income')),
                      DataColumn(label: Text('Level Income')),
                      DataColumn(label: Text('Team Income')),
                      DataColumn(label: Text('Other Income')),
                      DataColumn(label: Text('Gross Amount')),
                      DataColumn(label: Text('Admin Fee (5%)')),
                      DataColumn(label: Text('TDS (5%)')),
                      DataColumn(label: Text('Net Payable', style: TextStyle(color: Color(0xFFC9A24A)))),
                    ],
                    rows: _filteredReports.map((r) {
                      return DataRow(
                        cells: [
                          DataCell(Text('${r.srNo}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                          DataCell(Text(r.payoutNo, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                          DataCell(Text(r.loginId)),
                          DataCell(Text(r.firstName)),
                          DataCell(Text(r.closingDate)),
                          DataCell(Text(r.directIncome)),
                          DataCell(Text(r.levelIncome)),
                          DataCell(Text(r.teamIncome)),
                          DataCell(Text(r.otherIncome)),
                          DataCell(Text(r.grossAmount, style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataCell(Text(r.adminCharges, style: const TextStyle(color: Color(0xFFB4232C)))),
                          DataCell(Text(r.tdsAmount, style: const TextStyle(color: Color(0xFFB4232C)))),
                          DataCell(Text(r.netPayable, style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF2F7D52)))),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 100), // Bottom padding for floating bottom nav bar
        ],
      ),
    );
  }
}
