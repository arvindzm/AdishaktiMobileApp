import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_plot_models/payment_model.dart';
import '../../admin_plot_services/payment_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class PayEmiScreen extends StatefulWidget {
  const PayEmiScreen({super.key});

  @override
  State<PayEmiScreen> createState() => _PayEmiScreenState();
}

class _PayEmiScreenState extends State<PayEmiScreen> {
  final int _currentNavIndex = 1;
  final _bookingNoCtrl = TextEditingController(text: 'BK-2025-101');

  bool _isLoading = false;
  List<EmiScheduleItem> _schedule = [];

  @override
  void initState() {
    super.initState();
    _loadEmiSchedule();
  }

  @override
  void dispose() {
    _bookingNoCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadEmiSchedule() async {
    setState(() => _isLoading = true);
    final list = await PaymentService.fetchEmiSchedule(_bookingNoCtrl.text.trim());
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _schedule = list;
    });
  }

  void _payEmi(EmiScheduleItem item) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Pay Installment #${item.installmentNo}?'),
        content: Text('Amount: ₹ ${item.emiAmount.toStringAsFixed(0)} (Principal: ₹ ${item.principalAmount.toStringAsFixed(0)}, Interest: ₹ ${item.interestAmount.toStringAsFixed(0)}). Proceed with EMI payment?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(dialogCtx);
              setState(() => item.status = 'Paid');
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('EMI Installment #${item.installmentNo} marked as Paid!'), backgroundColor: AppColors.maroon, behavior: SnackBarBehavior.floating),
              );
            },
            child: const Text('Pay EMI Now'),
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
              child: Text(
                'Pay EMI',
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
        actions: [IconButton(icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26), onPressed: () => context.go('/notifications')), const SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('Pay Plot EMI Installment', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
            const SizedBox(height: 4),
            const Text('Lookup plot booking EMI schedule, due dates, principal, interest, and pay installment', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 16),

            // Search Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _bookingNoCtrl,
                      decoration: const InputDecoration(labelText: 'Booking Number / Plot No.', hintText: 'e.g. BK-2025-101', prefixIcon: Icon(Icons.price_check, color: AppColors.maroon)),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      onPressed: _loadEmiSchedule,
                      icon: const Icon(Icons.search, size: 18),
                      label: const Text('Get Details', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // EMI Schedule Table Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.event_repeat_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('EMI Payment Schedule', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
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
                                DataColumn(label: Text('Installment', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Due Date', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('EMI Amount', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Principal', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Interest', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Action', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                              ],
                              rows: _schedule.map((item) {
                                final isPaid = item.status == 'Paid';
                                return DataRow(cells: [
                                  DataCell(Text('#${item.installmentNo}', style: const TextStyle(fontWeight: FontWeight.bold))),
                                  DataCell(Text(item.dueDate)),
                                  DataCell(Text('₹ ${item.emiAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold))),
                                  DataCell(Text('₹ ${item.principalAmount.toStringAsFixed(0)}')),
                                  DataCell(Text('₹ ${item.interestAmount.toStringAsFixed(0)}')),
                                  DataCell(
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(color: isPaid ? const Color(0xFFDCFCE7) : const Color(0xFFFFF3DC), borderRadius: BorderRadius.circular(8)),
                                      child: Text(item.status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isPaid ? const Color(0xFF15803D) : Colors.orange.shade800)),
                                    ),
                                  ),
                                  DataCell(
                                    isPaid
                                        ? const Icon(Icons.check_circle, color: Colors.green, size: 20)
                                        : ElevatedButton(
                                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2), minimumSize: const Size(0, 30)),
                                            onPressed: () => _payEmi(item),
                                            child: const Text('Pay EMI', style: TextStyle(fontSize: 11)),
                                          ),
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
