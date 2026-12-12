import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../admin_ledger_models/ledger_model.dart';
import '../../admin_ledger_services/ledger_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class CustomerLedgerScreen extends StatefulWidget {
  const CustomerLedgerScreen({
    super.key,
    this.initialCustomerId,
  });

  final String? initialCustomerId;

  @override
  State<CustomerLedgerScreen> createState() => _CustomerLedgerScreenState();
}

class _CustomerLedgerScreenState extends State<CustomerLedgerScreen> {
  final int _currentNavIndex = 3;
  final TextEditingController _customerIdCtrl = TextEditingController(text: 'AJIC54343');

  bool _isLoading = false;
  CustomerLedgerItem? _customerSummary;
  List<FinancialTransaction> _transactions = [];

  @override
  void initState() {
    super.initState();
    if (widget.initialCustomerId != null && widget.initialCustomerId!.isNotEmpty) {
      _customerIdCtrl.text = widget.initialCustomerId!;
    }
    _searchCustomerLedger();
  }

  @override
  void dispose() {
    _customerIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchCustomerLedger() async {
    final id = _customerIdCtrl.text.trim();
    if (id.isEmpty) {
      _showSnackBar('Please enter Customer Login ID.', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    final res = await LedgerService.searchCustomerLedger(id);

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (res != null) {
        _customerSummary = res['customer'] as CustomerLedgerItem?;
        _transactions = (res['transactions'] as List<FinancialTransaction>?) ?? [];
      } else {
        _customerSummary = null;
        _transactions = [];
      }
    });
  }

  void _printLedgerModal() {
    if (_customerSummary == null) {
      _showSnackBar('Please search and load a customer first to print ledger.', isError: true);
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('OFFICIAL CUSTOMER LEDGER STATEMENT', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(modalContext)),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      const Text('ĀDI SHAKTI COLONISER & HOMEBUILDERS', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon, fontSize: 14)),
                      const Text('Customer Plot Statement', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                      const SizedBox(height: 6),
                      Text('${_customerSummary!.customerName} (${_customerSummary!.customerId})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Text('${_customerSummary!.propertyName} • ${_customerSummary!.plotNumber}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined, color: AppColors.maroon),
                  title: Text('Total Cost: ₹ ${_customerSummary!.totalPlotCost.toStringAsFixed(0)}'),
                  subtitle: Text('Total Received: ₹ ${_customerSummary!.totalReceived.toStringAsFixed(0)} • Balance Due: ₹ ${_customerSummary!.balanceDue.toStringAsFixed(0)}'),
                ),
                const SizedBox(height: 16),

                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.maroon,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.pop(modalContext);
                    _showSnackBar('Customer Ledger statement printed/exported to PDF!');
                  },
                  icon: const Icon(Icons.print_outlined, size: 18),
                  label: const Text('Print / Export PDF Statement'),
                ),
              ],
            ),
          ),
        );
      },
    );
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
                'Customer Financial Ledger',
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
              'Customer Financial Ledger',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              'Inspect plot payment statements, receipts, installment history, and outstanding balances',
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
                        Icon(Icons.person_search_outlined, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Search Customer',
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
                          controller: _customerIdCtrl,
                          decoration: InputDecoration(
                            labelText: 'Customer Login ID *',
                            hintText: 'Enter Customer ID (e.g. AJIC54343)',
                            prefixIcon: const Icon(Icons.badge_outlined, color: AppColors.maroon),
                            suffixIcon: _customerIdCtrl.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    onPressed: () => setState(() => _customerIdCtrl.clear()),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 16),

                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.maroon,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 46),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: _isLoading ? null : _searchCustomerLedger,
                                icon: const Icon(Icons.search, size: 18),
                                label: const Text('Get Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 46),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: _printLedgerModal,
                                icon: const Icon(Icons.print_outlined, size: 18, color: AppColors.maroon),
                                label: const Text('Print Ledger', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon)),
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
            const SizedBox(height: 20),

            if (_isLoading)
              const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
            else if (_customerSummary != null) ...[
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
                                Text(_customerSummary!.customerName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                                Text('ID: ${_customerSummary!.customerId} • ${_customerSummary!.propertyName} (${_customerSummary!.plotNumber})', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(8)),
                            child: const Text('Plot Booked', style: TextStyle(color: Color(0xFF15803D), fontWeight: FontWeight.bold, fontSize: 12)),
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
                            _summaryCol('TOTAL PLOT COST', '₹ ${_customerSummary!.totalPlotCost.toStringAsFixed(0)}', AppColors.maroon),
                            _summaryCol('TOTAL RECEIVED', '₹ ${_customerSummary!.totalReceived.toStringAsFixed(0)}', Colors.green.shade800),
                            _summaryCol('BALANCE DUE', '₹ ${_customerSummary!.balanceDue.toStringAsFixed(0)}', Colors.red.shade800),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Ledger Transactions Table Card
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
                            'Financial Statement & Payments',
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
                                  Text('No payment transactions recorded for this Customer.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.bold)),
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
                                  DataColumn(label: Text('Received (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green))),
                                  DataColumn(label: Text('Adjustment (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red))),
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
