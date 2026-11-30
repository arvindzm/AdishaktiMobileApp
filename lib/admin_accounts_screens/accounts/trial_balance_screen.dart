import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class TrialBalanceScreen extends StatefulWidget {
  const TrialBalanceScreen({super.key});

  @override
  State<TrialBalanceScreen> createState() => _TrialBalanceScreenState();
}

class _TrialBalanceScreenState extends State<TrialBalanceScreen> {
  final int _currentNavIndex = 0;

  DateTime? _fromDate;
  DateTime? _toDate;

  bool _isLoading = false;
  List<TrialBalanceItem> _items = [];

  @override
  void initState() {
    super.initState();
    _loadTrialBalance();
  }

  Future<void> _loadTrialBalance() async {
    if (_fromDate != null && _toDate != null && _toDate!.isBefore(_fromDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('To Date cannot be earlier than From Date.'), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
      );
      return;
    }

    setState(() => _isLoading = true);
    final list = await AccountsService.fetchTrialBalance(fromDate: _fromDate, toDate: _toDate);
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _items = list;
    });
  }

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.maroon),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
    }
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
              child: Text('Financial Ledger Statement', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text), overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [IconButton(icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26), onPressed: () => context.go('/notifications')), const SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('Trial Balance Statement', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
            const SizedBox(height: 4),
            const Text('Select date range to inspect debit, credit, and running company ledger balance', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 16),

            // Date Range Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppColors.maroon, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.calendar_today_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Select Date Range', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => _pickDate(true),
                                child: InputDecorator(
                                  decoration: const InputDecoration(labelText: 'From Date', prefixIcon: Icon(Icons.calendar_today_outlined, color: AppColors.maroon)),
                                  child: Text(_fromDate != null ? '${_fromDate!.day}/${_fromDate!.month}/${_fromDate!.year}' : 'Select Date', style: TextStyle(color: _fromDate != null ? AppColors.text : AppColors.muted)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: InkWell(
                                onTap: () => _pickDate(false),
                                child: InputDecorator(
                                  decoration: const InputDecoration(labelText: 'To Date', prefixIcon: Icon(Icons.calendar_month_outlined, color: AppColors.maroon)),
                                  child: Text(_toDate != null ? '${_toDate!.day}/${_toDate!.month}/${_toDate!.year}' : 'Select Date', style: TextStyle(color: _toDate != null ? AppColors.text : AppColors.muted)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          onPressed: _loadTrialBalance,
                          icon: const Icon(Icons.analytics_outlined, size: 18),
                          label: const Text('Generate Ledger', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Transactions Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.list_alt, color: Colors.white, size: 20), SizedBox(width: 8), Text('Transaction History', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: _isLoading
                        ? const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
                        : _items.isEmpty
                            ? Container(
                                padding: const EdgeInsets.all(28),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(16)),
                                child: const Column(
                                  children: [
                                    Icon(Icons.account_balance_wallet_outlined, size: 48, color: AppColors.muted),
                                    SizedBox(height: 8),
                                    Text('No transactions found for the selected period.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              )
                            : SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  headingRowColor: WidgetStateProperty.all(const Color(0xFFFFF9EE)),
                                  columnSpacing: 18,
                                  columns: const [
                                    DataColumn(label: Text('Sr No.', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                    DataColumn(label: Text('Date', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                    DataColumn(label: Text('Narration / Details', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                    DataColumn(label: Text('Credit (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green))),
                                    DataColumn(label: Text('Debit (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red))),
                                    DataColumn(label: Text('Balance (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                  ],
                                  rows: _items.map((item) => DataRow(cells: [
                                    DataCell(Text(item.srNo)),
                                    DataCell(Text(item.date)),
                                    DataCell(Text(item.narration, style: const TextStyle(fontWeight: FontWeight.bold))),
                                    DataCell(Text(item.creditAmount > 0 ? '₹ ${item.creditAmount.toStringAsFixed(0)}' : '-', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
                                    DataCell(Text(item.debitAmount > 0 ? '₹ ${item.debitAmount.toStringAsFixed(0)}' : '-', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
                                    DataCell(Text('₹ ${item.balance.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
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
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}
