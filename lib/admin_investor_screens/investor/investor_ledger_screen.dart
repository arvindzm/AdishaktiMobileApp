import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../admin_investor_models/investor_model.dart';
import '../../admin_investor_services/investor_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class InvestorLedgerScreen extends StatefulWidget {
  const InvestorLedgerScreen({
    super.key,
    this.initialInvestorCode,
  });

  final String? initialInvestorCode;

  @override
  State<InvestorLedgerScreen> createState() => _InvestorLedgerScreenState();
}

class _InvestorLedgerScreenState extends State<InvestorLedgerScreen> {
  final int _currentNavIndex = 0;
  final TextEditingController _investorCodeCtrl = TextEditingController(text: 'INV-1001');

  bool _isLoading = false;
  InvestorRecord? _investorDetails;
  List<InvestorLedgerTransaction> _transactions = [];

  @override
  void initState() {
    super.initState();
    if (widget.initialInvestorCode != null && widget.initialInvestorCode!.isNotEmpty) {
      _investorCodeCtrl.text = widget.initialInvestorCode!;
    }
    _searchInvestorLedger();
  }

  @override
  void dispose() {
    _investorCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchInvestorLedger() async {
    final code = _investorCodeCtrl.text.trim();
    if (code.isEmpty) {
      _showSnackBar('Please enter an Investor Code.', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    final details = await InvestorService.fetchInvestorDetails(code);
    final txns = await InvestorService.fetchInvestorLedger(code);

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _investorDetails = details;
      _transactions = txns;
    });
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : AppColors.maroon,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double totalCredit = 0.0;
    double totalDebit = 0.0;

    for (final t in _transactions) {
      totalCredit += t.creditAmount;
      totalDebit += t.debitAmount;
    }
    final netBalance = totalCredit - totalDebit;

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
                'Investor Ledger',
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
            // Page Heading
            const Text(
              'Investor Financial Ledger',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              'Inspect capital investment statements, equity share payouts, credits, and debits',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 16),

            // Search Card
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
                        Icon(Icons.search, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Search Investor Ledger',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _investorCodeCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Investor Code *',
                              hintText: 'e.g. INV-1001',
                              prefixIcon: Icon(Icons.badge_outlined, color: AppColors.maroon),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.maroon,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _isLoading ? null : _searchInvestorLedger,
                          icon: const Icon(Icons.receipt_long, size: 18),
                          label: const Text('Search Ledger', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (_isLoading)
              const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
            else if (_investorDetails != null) ...[
              // Summary Details Card
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_investorDetails!.displayName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                                Text('Code: ${_investorDetails!.investorId} • Type: ${_investorDetails!.investorType} (${_investorDetails!.interestType})', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(8)),
                            child: Text('${_investorDetails!.investorPercentage}% Equity', style: const TextStyle(color: Color(0xFF15803D), fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text('Address: ${_investorDetails!.address}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      const Divider(height: 24),

                      // Financial Summary Box
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.cream,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.gold),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _summaryCol('TOTAL CREDITS', '₹ ${totalCredit.toStringAsFixed(0)}', Colors.green.shade800),
                            _summaryCol('TOTAL DEBITS', '₹ ${totalDebit.toStringAsFixed(0)}', Colors.red.shade800),
                            _summaryCol('NET BALANCE', '₹ ${netBalance.toStringAsFixed(0)}', AppColors.maroon),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Ledger Statement Table Card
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
                          Icon(Icons.list_alt_outlined, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Ledger Statement & Transactions',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: _transactions.isEmpty
                          ? Container(
                              padding: const EdgeInsets.all(28),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(16)),
                              child: const Column(
                                children: [
                                  Icon(Icons.receipt_long_outlined, size: 48, color: AppColors.muted),
                                  SizedBox(height: 8),
                                  Text('No ledger transactions recorded for this Investor Code.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            )
                          : SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: DataTable(
                                headingRowColor: WidgetStateProperty.all(const Color(0xFFFFF9EE)),
                                columnSpacing: 18,
                                columns: const [
                                  DataColumn(label: Text('#', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                  DataColumn(label: Text('Txn Date', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                  DataColumn(label: Text('Particulars', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                  DataColumn(label: Text('Credit (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green))),
                                  DataColumn(label: Text('Debit (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red))),
                                  DataColumn(label: Text('Mode', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                  DataColumn(label: Text('Narration', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                ],
                                rows: List.generate(_transactions.length, (idx) {
                                  final txn = _transactions[idx];
                                  return DataRow(cells: [
                                    DataCell(Text('${idx + 1}')),
                                    DataCell(Text(txn.transactionDate)),
                                    DataCell(Text(txn.particular, style: const TextStyle(fontWeight: FontWeight.bold))),
                                    DataCell(Text(txn.creditAmount > 0 ? '₹ ${txn.creditAmount.toStringAsFixed(0)}' : '-', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green))),
                                    DataCell(Text(txn.debitAmount > 0 ? '₹ ${txn.debitAmount.toStringAsFixed(0)}' : '-', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red))),
                                    DataCell(Text(txn.mode)),
                                    DataCell(Text(txn.narration)),
                                  ]);
                                }),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  Widget _summaryCol(String title, String val, Color valColor) {
    return Column(
      children: [
        Text(title, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.muted)),
        const SizedBox(height: 4),
        Text(val, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: valColor)),
      ],
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}
