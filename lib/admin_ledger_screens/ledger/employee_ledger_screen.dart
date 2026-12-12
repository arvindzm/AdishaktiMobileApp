import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../admin_ledger_models/ledger_model.dart';
import '../../admin_ledger_services/ledger_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class EmployeeLedgerScreen extends StatefulWidget {
  const EmployeeLedgerScreen({
    super.key,
    this.initialEmpCode,
  });

  final String? initialEmpCode;

  @override
  State<EmployeeLedgerScreen> createState() => _EmployeeLedgerScreenState();
}

class _EmployeeLedgerScreenState extends State<EmployeeLedgerScreen> {
  final int _currentNavIndex = 0;
  final TextEditingController _empCodeCtrl = TextEditingController();

  bool _hasSearched = false;
  bool _isLoading = false;
  EmployeeLedgerItem? _employeeSummary;
  List<FinancialTransaction> _transactions = [];

  @override
  void initState() {
    super.initState();
    if (widget.initialEmpCode != null && widget.initialEmpCode!.isNotEmpty) {
      _empCodeCtrl.text = widget.initialEmpCode!;
      _searchEmployeeLedger();
    }
  }

  @override
  void dispose() {
    _empCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchEmployeeLedger() async {
    final code = _empCodeCtrl.text.trim();
    if (code.isEmpty) {
      _showSnackBar('Please enter Employee Login ID.', isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
      _hasSearched = true;
    });

    final res = await LedgerService.searchEmployeeLedger(code);

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (res != null) {
        _employeeSummary = res['employee'] as EmployeeLedgerItem?;
        _transactions = (res['transactions'] as List<FinancialTransaction>?) ?? [];
      } else {
        _employeeSummary = null;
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
                'Employee Financial Ledger',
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
              'Employee Financial Ledger',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              'Inspect monthly salary credits, advance payments, and net employee balances',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 16),

            // Search Employee Card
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
                          'Search Employee',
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
                          controller: _empCodeCtrl,
                          decoration: InputDecoration(
                            labelText: 'Employee Login ID *',
                            hintText: 'e.g. EMP-1001',
                            prefixIcon: const Icon(Icons.person, color: AppColors.maroon),
                            suffixIcon: _empCodeCtrl.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    onPressed: () => setState(() => _empCodeCtrl.clear()),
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
                          onPressed: _isLoading ? null : _searchEmployeeLedger,
                          icon: const Icon(Icons.search, size: 18),
                          label: const Text('View Ledger', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (!_hasSearched)
              Container(
                padding: const EdgeInsets.all(32),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE2E8F0))),
                child: const Column(
                  children: [
                    Icon(Icons.badge_outlined, size: 52, color: AppColors.muted),
                    SizedBox(height: 12),
                    Text('Enter Employee Login ID to view the financial ledger.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.center),
                  ],
                ),
              )
            else if (_isLoading)
              const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
            else if (_employeeSummary != null) ...[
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
                                Text(_employeeSummary!.empName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                                Text('Code: ${_employeeSummary!.empCode} • ${_employeeSummary!.designation} (${_employeeSummary!.department})', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(8)),
                            child: const Text('Active Staff', style: TextStyle(color: Color(0xFF15803D), fontWeight: FontWeight.bold, fontSize: 12)),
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
                            _summaryCol('GROSS SALARY', '₹ ${_employeeSummary!.grossSalary.toStringAsFixed(0)}', Colors.green.shade800),
                            _summaryCol('TOTAL ADVANCES', '₹ ${_employeeSummary!.totalAdvance.toStringAsFixed(0)}', Colors.red.shade800),
                            _summaryCol('NET PAYABLE', '₹ ${_employeeSummary!.netBalance.toStringAsFixed(0)}', AppColors.maroon),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Salary Statement Table Card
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
                            'Salary & Advance Statement',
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
                                  Text('No financial transactions recorded for this Employee.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.bold)),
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
                                  DataColumn(label: Text('Narration / Details', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                  DataColumn(label: Text('Salary Credit (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green))),
                                  DataColumn(label: Text('Advance Debit (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red))),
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
