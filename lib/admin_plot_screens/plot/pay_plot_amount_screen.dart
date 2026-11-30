import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_plot_models/payment_model.dart';
import '../../admin_plot_services/payment_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class PayPlotAmountScreen extends StatefulWidget {
  const PayPlotAmountScreen({super.key});

  @override
  State<PayPlotAmountScreen> createState() => _PayPlotAmountScreenState();
}

class _PayPlotAmountScreenState extends State<PayPlotAmountScreen> {
  final int _currentNavIndex = 1;
  final _plotNoCtrl = TextEditingController(text: 'Plot #102');
  final _amountCtrl = TextEditingController();
  final _bankTxnCtrl = TextEditingController();

  bool _isSaving = false;

  @override
  void dispose() {
    _plotNoCtrl.dispose();
    _amountCtrl.dispose();
    _bankTxnCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitPayment() async {
    final amt = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid plot payment amount.'), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
      );
      return;
    }

    setState(() => _isSaving = true);

    final payment = PlotPaymentRecord(
      id: 'PMT-${DateTime.now().millisecondsSinceEpoch}',
      receiptNo: 'RCP-2025-${100 + DateTime.now().second}',
      bookingNumber: 'BK-2025-101',
      customerName: 'Rajesh Kumar',
      plotNumber: _plotNoCtrl.text.trim(),
      paymentAmount: amt,
      paymentDate: '01/02/2025',
      paymentMode: 'RTGS/NEFT',
      bankDetails: _bankTxnCtrl.text.trim().isNotEmpty ? _bankTxnCtrl.text.trim() : 'SBI Main Branch (Ref #981023)',
    );

    final success = await PaymentService.submitPayment(payment);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment of ₹ ${amt.toStringAsFixed(0)} submitted successfully! Receipt: ${payment.receiptNo}'), backgroundColor: AppColors.maroon, behavior: SnackBarBehavior.floating),
      );
      _amountCtrl.clear();
      _bankTxnCtrl.clear();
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
              child: Text(
                'Pay Plot Amount',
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
            const Text('Pay Plot Amount', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
            const SizedBox(height: 4),
            const Text('Lookup plot booking and record installment/part payment receipts', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 16),

            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppColors.maroon, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.payments_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Plot Lookup & Payment Entry', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _plotNoCtrl,
                          decoration: const InputDecoration(labelText: 'Plot Number / Booking No. *', hintText: 'e.g. Plot #102 / BK-2025-101', prefixIcon: Icon(Icons.numbers, color: AppColors.maroon)),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _amountCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Payment Amount (₹) *', hintText: 'e.g. 500000', prefixIcon: Icon(Icons.price_check, color: AppColors.maroon)),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _bankTxnCtrl,
                          decoration: const InputDecoration(labelText: 'Bank / Txn Ref No.', hintText: 'e.g. RTGS Ref #981023', prefixIcon: Icon(Icons.account_balance, color: AppColors.maroon)),
                        ),
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          onPressed: _isSaving ? null : _submitPayment,
                          icon: _isSaving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.check_circle_rounded, size: 20),
                          label: Text(_isSaving ? 'Processing...' : 'Submit Plot Payment', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ],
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
