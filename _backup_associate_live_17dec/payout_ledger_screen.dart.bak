import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/payout_model.dart';
import '../services/payout_service.dart';
import '../widgets/payout_empty_state.dart';
import '../widgets/payout_summary_card.dart';

class PayoutLedgerScreen extends StatefulWidget {
  const PayoutLedgerScreen({super.key});

  @override
  State<PayoutLedgerScreen> createState() => _PayoutLedgerScreenState();
}

class _PayoutLedgerScreenState extends State<PayoutLedgerScreen> {
  List<PayoutLedgerItem> _ledgerList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLedger();
  }

  void _loadLedger() async {
    setState(() => _isLoading = true);
    final list = await PayoutService.fetchLedgerHistory();
    if (!mounted) return;
    setState(() {
      _ledgerList = list;
      _isLoading = false;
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
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
            ),
            child: const Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.receipt_long_outlined, color: AppColors.maroon, size: 22),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Payout Ledger & Financial Statement',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Complete passbook ledger statement of credits, debit deductions and net wallet balance.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Associate & Banking Summary Cards Row
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 700 ? 3 : 1;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: constraints.maxWidth > 700 ? 2.2 : 2.8,
                children: const [
                  PayoutSummaryCard(
                    title: 'Rajesh Sharma',
                    subtitle: 'ID: AS-10294 • Root (25%)',
                    amount: 'AS-10294',
                    gradientColors: [Color(0xFF8E1B22), Color(0xFF6B0F1A), Color(0xFF3A0A10)],
                    icon: Icons.person_pin_outlined,
                    badgeText: 'PROFILE',
                  ),
                  PayoutSummaryCard(
                    title: 'State Bank of India',
                    subtitle: 'A/C: ****3645 • SBIN0001234',
                    amount: 'SBI ****3645',
                    gradientColors: [Color(0xFF3F5E78), Color(0xFF3F5E78), Color(0xFF34506A)],
                    icon: Icons.account_balance_outlined,
                    badgeText: 'VERIFIED',
                  ),
                  PayoutSummaryCard(
                    title: 'Advance Balance',
                    subtitle: 'Current Field Advance',
                    amount: '₹ 7,500.00',
                    gradientColors: [Color(0xFFB7832F), Color(0xFFB7832F), Color(0xFF8A6420)],
                    icon: Icons.price_check_outlined,
                    badgeText: 'ADVANCE',
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // Transaction Ledger Table
          if (_ledgerList.isEmpty)
            const PayoutEmptyState(
              title: 'No Transaction Ledger Records',
              subtitle: 'No transaction statement exists for the selected account.',
              icon: Icons.receipt_long_outlined,
            )
          else
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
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
                      DataColumn(label: Text('Date & Particulars')),
                      DataColumn(label: Text('Ref / Mode')),
                      DataColumn(label: Text('Credit (+)', style: TextStyle(color: Color(0xFF6FB48A)))),
                      DataColumn(label: Text('Debit (-)', style: TextStyle(color: Color(0xFFD46A70)))),
                      DataColumn(label: Text('Net Balance', style: TextStyle(color: Color(0xFFC9A24A)))),
                    ],
                    rows: _ledgerList.map((item) {
                      final isCredit = item.credit != '₹ 0.00';
                      return DataRow(
                        cells: [
                          DataCell(Text('${item.srNo}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(item.particulars, style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(item.date, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                              ],
                            ),
                          ),
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(item.paymentMode),
                                Text(item.referenceNo, style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
                              ],
                            ),
                          ),
                          DataCell(Text(item.credit, style: TextStyle(fontWeight: FontWeight.bold, color: isCredit ? const Color(0xFF2F7D52) : AppColors.muted))),
                          DataCell(Text(item.debit, style: TextStyle(fontWeight: FontWeight.bold, color: !isCredit ? const Color(0xFFB4232C) : AppColors.muted))),
                          DataCell(Text(item.netBalance, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.maroon))),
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
