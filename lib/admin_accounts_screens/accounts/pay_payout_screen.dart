import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class PayPayoutScreen extends StatefulWidget {
  const PayPayoutScreen({super.key});

  @override
  State<PayPayoutScreen> createState() => _PayPayoutScreenState();
}

class _PayPayoutScreenState extends State<PayPayoutScreen> {
  final int _currentNavIndex = 0;

  bool _isLoading = false;
  bool _isClosing = false;
  List<PendingPayoutItem> _items = [];

  @override
  void initState() {
    super.initState();
    _loadPayouts();
  }

  Future<void> _loadPayouts() async {
    setState(() => _isLoading = true);
    final list = await AccountsService.fetchPendingPayouts();
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _items = list;
    });
  }

  void _runPayoutClosing() {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Run Payout Closing?'),
        content: const Text('This will process monthly associate commission payouts, deduct TDS, and transfer net earnings to associate wallets. Proceed with closing?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              setState(() => _isClosing = true);
              final success = await AccountsService.runPayoutClosing();
              if (!mounted) return;
              setState(() => _isClosing = false);
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Monthly Payout Closing executed successfully!'), backgroundColor: AppColors.maroon, behavior: SnackBarBehavior.floating),
                );
                _loadPayouts();
              }
            },
            child: const Text('Run Closing'),
          ),
        ],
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
        leading: Builder(builder: (ctx) => IconButton(icon: const Icon(Icons.menu_rounded, color: AppColors.text, size: 28), onPressed: () => Scaffold.of(ctx).openDrawer())),
        title: Row(
          children: [
            Image.asset(AppAssets.logo, height: 40, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.home_work_rounded, color: AppColors.maroon, size: 28)),
            const SizedBox(width: 8),
            const Flexible(
              child: Text('Pay Associate Payout', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text), overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [IconButton(icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26), onPressed: () => context.go('/notifications')), const SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pay Associate Payout', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
                      SizedBox(height: 4),
                      Text('Inspect associate pending commission payouts & run monthly closing', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: _isClosing ? null : _runPayoutClosing,
                  icon: _isClosing ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.play_circle_outline, size: 18),
                  label: const Text('Run Payout Closing', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Payout List Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppColors.maroon, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.payments_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Associates Pending Payout Balance', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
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
                                    Icon(Icons.check_circle_outline, size: 48, color: Colors.green),
                                    SizedBox(height: 8),
                                    Text('No associates with pending payout balance.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.bold)),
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
                                    DataColumn(label: Text('Associate ID', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                    DataColumn(label: Text('Associate Name', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                    DataColumn(label: Text('Wallet Balance (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                    DataColumn(label: Text('Pending Payout (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                    DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                  ],
                                  rows: _items.map((item) => DataRow(cells: [
                                    DataCell(Text(item.srNo)),
                                    DataCell(Text(item.associateId, style: const TextStyle(fontWeight: FontWeight.bold))),
                                    DataCell(Text(item.associateName, style: const TextStyle(fontWeight: FontWeight.bold))),
                                    DataCell(Text('₹ ${item.walletBalance.toStringAsFixed(0)}')),
                                    DataCell(Text('₹ ${item.pendingAmount.toStringAsFixed(0)}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
                                    DataCell(
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(color: const Color(0xFFFFF3DC), borderRadius: BorderRadius.circular(8)),
                                        child: Text(item.status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.orange.shade800)),
                                      ),
                                    ),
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
