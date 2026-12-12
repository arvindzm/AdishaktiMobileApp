import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../admin_ledger_models/ledger_model.dart';
import '../../admin_ledger_services/ledger_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class AssociateLedgerScreen extends StatefulWidget {
  const AssociateLedgerScreen({
    super.key,
    this.initialQuery,
  });

  final String? initialQuery;

  @override
  State<AssociateLedgerScreen> createState() => _AssociateLedgerScreenState();
}

class _AssociateLedgerScreenState extends State<AssociateLedgerScreen> {
  final int _currentNavIndex = 0;
  final TextEditingController _searchCtrl = TextEditingController(text: 'AS-10201');

  bool _isLoading = false;
  AssociateLedgerItem? _associateSummary;
  List<FinancialTransaction> _transactions = [];

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _searchCtrl.text = widget.initialQuery!;
    }
    _searchAssociateLedger();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchAssociateLedger() async {
    final query = _searchCtrl.text.trim();
    if (query.isEmpty) {
      _showSnackBar('Please enter Associate Name or Login ID.', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    final res = await LedgerService.searchAssociateLedger(query);

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (res != null) {
        _associateSummary = res['associate'] as AssociateLedgerItem?;
        _transactions = (res['transactions'] as List<FinancialTransaction>?) ?? [];
      } else {
        _associateSummary = null;
        _transactions = [];
      }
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
                'Associate Financial Ledger',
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
              'Associate Financial Ledger',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              'Search and inspect commission statements, payout transactions, and balances',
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
                        Icon(Icons.badge_outlined, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Search Associate',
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
                          controller: _searchCtrl,
                          decoration: InputDecoration(
                            labelText: 'Search Associate Name or Login ID *',
                            hintText: 'Type name or ID to search...',
                            prefixIcon: const Icon(Icons.search, color: AppColors.maroon),
                            suffixIcon: _searchCtrl.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    onPressed: () => setState(() => _searchCtrl.clear()),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 16),

                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.maroon,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 46),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _isLoading ? null : _searchAssociateLedger,
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          label: const Text('View Ledger', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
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
            else if (_associateSummary != null) ...[
              // Summary Box Card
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
                                Text(_associateSummary!.associateName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                                Text('Code: ${_associateSummary!.associateCode} • ${_associateSummary!.designation}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(8)),
                            child: const Text('Active Associate', style: TextStyle(color: Color(0xFF15803D), fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ],
                      ),
                      const Divider(height: 24),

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
                            _summaryCol('TOTAL COMMISSION', '₹ ${_associateSummary!.totalCommission.toStringAsFixed(0)}', Colors.green.shade800),
                            _summaryCol('TOTAL PAID', '₹ ${_associateSummary!.totalPaid.toStringAsFixed(0)}', Colors.red.shade800),
                            _summaryCol('NET BALANCE', '₹ ${_associateSummary!.balanceAmount.toStringAsFixed(0)}', AppColors.maroon),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Ledger Transactions Statement Table Card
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
                            'Financial Statement & Transactions',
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
                                  Icon(Icons.menu_book_outlined, size: 48, color: AppColors.muted),
                                  SizedBox(height: 8),
                                  Text('No ledger transactions recorded for this Associate.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.bold)),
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
                                  DataColumn(label: Text('Particulars / Narration', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                  DataColumn(label: Text('Commission (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green))),
                                  DataColumn(label: Text('Payout (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red))),
                                  DataColumn(label: Text('Mode', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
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
