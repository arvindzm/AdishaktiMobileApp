import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/payout_model.dart';
import '../../profile/services/associate_profile_service.dart';
import '../../common/associate_api.dart';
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
  String _name = '';
  String _loginId = '';
  String _designation = '';
  String _bankName = '';
  String _account = '';
  String _ifsc = '';
  double _advance = 0;

  String get _maskedAccount => _account.length > 4 ? '****${_account.substring(_account.length - 4)}' : (_account.isEmpty ? 'Not added' : _account);

  @override
  void initState() {
    super.initState();
    _loadLedger();
  }

  void _loadLedger() async {
    setState(() => _isLoading = true);
    final list = await PayoutService.fetchLedgerHistory();
    try {
      final pr = await AssociateProfileService.fetchProfile();
      _name = '${pr.firstName} ${pr.lastName}'.trim();
      _loginId = pr.loginId;
      _designation = pr.designation;
      _bankName = pr.bankName;
      _account = pr.accountNumber;
      _ifsc = pr.ifsc;
    } catch (_) {}
    try {
      _advance = (await PayoutService.fetchTotals())['advance'] ?? 0;
    } catch (_) {}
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
            elevation: 3,
            shadowColor: AppColors.maroon.withValues(alpha: 0.10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.line),
            ),
            child: const Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.all(Radius.circular(12))),
                        child: SizedBox(width: 40, height: 40, child: Icon(Icons.receipt_long_outlined, color: AppColors.goldLight, size: 20)),
                      ),
                      SizedBox(width: 4),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Payout Ledger & Financial Statement',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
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
                children: [
                  PayoutSummaryCard(
                    title: _name.isNotEmpty ? _name : 'Associate',
                    subtitle: 'ID: ${_loginId.isNotEmpty ? _loginId : '-'}${_designation.isNotEmpty ? ' • $_designation' : ''}',
                    amount: _loginId.isNotEmpty ? _loginId : '-',
                    gradientColors: const [Color(0xFF8E1B22), Color(0xFF6B0F1A), Color(0xFF3A0A10)],
                    icon: Icons.person_pin_outlined,
                    badgeText: 'PROFILE',
                  ),
                  PayoutSummaryCard(
                    title: _bankName.isNotEmpty ? _bankName : 'Bank details',
                    subtitle: 'A/C: $_maskedAccount${_ifsc.isNotEmpty ? ' • $_ifsc' : ''}',
                    amount: _bankName.isNotEmpty ? '$_bankName $_maskedAccount' : 'Not added',
                    gradientColors: const [Color(0xFF3F5E78), Color(0xFF3F5E78), Color(0xFF34506A)],
                    icon: Icons.account_balance_outlined,
                    badgeText: _account.isNotEmpty ? 'BANK' : 'PENDING',
                  ),
                  PayoutSummaryCard(
                    title: 'Advance Balance',
                    subtitle: 'Total advance received',
                    amount: AssociateApi.rupees(_advance),
                    gradientColors: const [Color(0xFFB7832F), Color(0xFFB7832F), Color(0xFF8A6420)],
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
