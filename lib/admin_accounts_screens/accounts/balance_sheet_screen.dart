import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class BalanceSheetScreen extends StatefulWidget {
  const BalanceSheetScreen({super.key});

  @override
  State<BalanceSheetScreen> createState() => _BalanceSheetScreenState();
}

class _BalanceSheetScreenState extends State<BalanceSheetScreen> {
  final int _currentNavIndex = 0;
  bool _isLoading = false;
  List<BalanceSheetItem> _items = [];

  @override
  void initState() {
    super.initState();
    _loadBalanceSheet();
  }

  Future<void> _loadBalanceSheet() async {
    setState(() => _isLoading = true);
    final list = await AccountsService.fetchBalanceSheet();
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _items = list;
    });
  }

  @override
  Widget build(BuildContext context) {
    double totalDr = 0.0;
    double totalCr = 0.0;

    for (final i in _items) {
      totalDr += i.debitAmount;
      totalCr += i.creditAmount;
    }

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
              child: Text('Financial Balance Sheet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text), overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [IconButton(icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26), onPressed: () => context.go('/notifications')), const SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('Financial Balance Sheet', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
            const SizedBox(height: 4),
            const Text('Company land assets, liabilities, customer booking advances, and net financial position', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 16),

            // Highlights
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.gold)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _statCol('TOTAL ASSETS (Dr)', '₹ ${totalDr.toStringAsFixed(0)}', AppColors.maroon),
                  _statCol('TOTAL LIABILITIES (Cr)', '₹ ${totalCr.toStringAsFixed(0)}', Colors.orange.shade800),
                  _statCol('NET EQUITY POSITION', '₹ ${(totalDr - totalCr).toStringAsFixed(0)}', Colors.green.shade800),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Balance Sheet Table Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppColors.maroon, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.balance_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Company Assets & Liabilities Summary', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: _isLoading
                        ? const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              headingRowColor: WidgetStateProperty.all(const Color(0xFFFFF9EE)),
                              columnSpacing: 18,
                              columns: const [
                                DataColumn(label: Text('Sr No.', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Particulars / Head', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Txn No.', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Date', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Debit (Dr)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red))),
                                DataColumn(label: Text('Credit (Cr)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green))),
                                DataColumn(label: Text('Balance Amount', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                              ],
                              rows: _items.map((item) => DataRow(cells: [
                                DataCell(Text(item.srNo)),
                                DataCell(Text(item.particular, style: const TextStyle(fontWeight: FontWeight.bold))),
                                DataCell(Text(item.transactionNo)),
                                DataCell(Text(item.transactionDate)),
                                DataCell(Text(item.debitAmount > 0 ? '₹ ${item.debitAmount.toStringAsFixed(0)}' : '-', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
                                DataCell(Text(item.creditAmount > 0 ? '₹ ${item.creditAmount.toStringAsFixed(0)}' : '-', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
                                DataCell(Text('₹ ${item.balanceAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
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

  Widget _statCol(String title, String val, Color c) {
    return Column(
      children: [
        Text(title, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.muted)),
        const SizedBox(height: 4),
        Text(val, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: c)),
      ],
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}
