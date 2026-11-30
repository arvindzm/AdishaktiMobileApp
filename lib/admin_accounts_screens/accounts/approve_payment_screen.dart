import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class ApprovePaymentScreen extends StatefulWidget {
  const ApprovePaymentScreen({super.key});

  @override
  State<ApprovePaymentScreen> createState() => _ApprovePaymentScreenState();
}

class _ApprovePaymentScreenState extends State<ApprovePaymentScreen> {
  final int _currentNavIndex = 0;

  final _customerLoginIdCtrl = TextEditingController();
  final _bookingNoCtrl = TextEditingController();
  final _associateIdCtrl = TextEditingController();

  bool _isLoading = false;
  List<PendingPaymentItem> _items = [];

  @override
  void initState() {
    super.initState();
    _loadPendingPayments();
  }

  @override
  void dispose() {
    _customerLoginIdCtrl.dispose();
    _bookingNoCtrl.dispose();
    _associateIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPendingPayments() async {
    setState(() => _isLoading = true);
    final list = await AccountsService.fetchPendingPayments(query: _customerLoginIdCtrl.text.trim());
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _items = list;
    });
  }

  void _handleApproval(PendingPaymentItem item, bool approve) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(approve ? 'Approve Payment Transaction?' : 'Reject Payment Transaction?'),
        content: Text('Are you sure you want to ${approve ? 'approve' : 'reject'} payment for ${item.customerDetails}? Amount: ₹ ${item.amount.toStringAsFixed(0)}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: approve ? Colors.green : Colors.red, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(dialogCtx);
              setState(() {
                item.status = approve ? 'Approved' : 'Rejected';
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Payment for ${item.customerDetails} ${approve ? 'Approved' : 'Rejected'} successfully!'),
                  backgroundColor: approve ? Colors.green : Colors.red,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: Text(approve ? 'Approve' : 'Reject'),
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
              child: Text('Payment Verification & Approval', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text), overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [IconButton(icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26), onPressed: () => context.go('/notifications')), const SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('Payment Verification & Approval', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
            const SizedBox(height: 4),
            const Text('Find pending customer plot booking payments and authorize transactions', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 16),

            // Find Pending Payments Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppColors.maroon, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.rule_folder_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Find Pending Payments', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _customerLoginIdCtrl,
                                decoration: const InputDecoration(labelText: 'Customer Login ID', hintText: 'e.g. CUST-1001', prefixIcon: Icon(Icons.person, color: AppColors.maroon)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _bookingNoCtrl,
                                decoration: const InputDecoration(labelText: 'Booking No.', hintText: 'e.g. BK-1001', prefixIcon: Icon(Icons.bookmark_outline, color: AppColors.maroon)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        TextField(
                          controller: _associateIdCtrl,
                          decoration: const InputDecoration(labelText: 'Associate ID', hintText: 'e.g. AS-10201', prefixIcon: Icon(Icons.badge_outlined, color: AppColors.maroon)),
                        ),
                        const SizedBox(height: 14),

                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          onPressed: _loadPendingPayments,
                          icon: const Icon(Icons.search, size: 18),
                          label: const Text('Get Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Pending Transactions Table Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.list_alt, color: Colors.white, size: 20), SizedBox(width: 8), Text('Pending Transactions for Approval', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: _isLoading
                        ? const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              headingRowColor: WidgetStateProperty.all(const Color(0xFFFFF9EE)),
                              columnSpacing: 16,
                              columns: const [
                                DataColumn(label: Text('Sr No.', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Associate Details', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Customer Details', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Plot Info', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Payment Mode', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Txn Details', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Amount', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                              ],
                              rows: _items.map((item) {
                                final isPending = item.status == 'Pending';
                                return DataRow(cells: [
                                  DataCell(Text(item.srNo)),
                                  DataCell(Text(item.associateDetails)),
                                  DataCell(Text(item.customerDetails, style: const TextStyle(fontWeight: FontWeight.bold))),
                                  DataCell(Text(item.plotInfo)),
                                  DataCell(Text(item.paymentMode)),
                                  DataCell(Text(item.transactionDetails)),
                                  DataCell(Text('₹ ${item.amount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                  DataCell(
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: item.status == 'Approved'
                                            ? const Color(0xFFDCFCE7)
                                            : item.status == 'Rejected'
                                                ? const Color(0xFFFEE2E2)
                                                : const Color(0xFFFFF3DC),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(item.status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: item.status == 'Approved' ? const Color(0xFF15803D) : item.status == 'Rejected' ? Colors.red : Colors.orange.shade800)),
                                    ),
                                  ),
                                  DataCell(
                                    isPending
                                        ? Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(icon: const Icon(Icons.check_circle, color: Colors.green, size: 22), onPressed: () => _handleApproval(item, true)),
                                              IconButton(icon: const Icon(Icons.cancel, color: Colors.red, size: 22), onPressed: () => _handleApproval(item, false)),
                                            ],
                                          )
                                        : Text(item.status, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                                  ),
                                ]);
                              }).toList(),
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
