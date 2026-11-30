import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_plot_models/plot_cancellation_model.dart';
import '../../admin_plot_services/plot_cancellation_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class CancelPlotScreen extends StatefulWidget {
  const CancelPlotScreen({super.key});

  @override
  State<CancelPlotScreen> createState() => _CancelPlotScreenState();
}

class _CancelPlotScreenState extends State<CancelPlotScreen> {
  final int _currentNavIndex = 1;
  final _bookingNoCtrl = TextEditingController(text: 'BK-2025-101');
  final _reasonCtrl = TextEditingController(text: 'Customer financial emergency cancellation request.');
  final _refundCtrl = TextEditingController(text: '450000');

  bool _isSaving = false;

  @override
  void dispose() {
    _bookingNoCtrl.dispose();
    _reasonCtrl.dispose();
    _refundCtrl.dispose();
    super.dispose();
  }

  void _confirmCancellation() {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Confirm Plot Cancellation?'),
        content: Text('Are you sure you want to cancel booking ${_bookingNoCtrl.text}? Refund Amount: ₹ ${_refundCtrl.text}. This action will release the plot back to available inventory.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              setState(() => _isSaving = true);

              final cancellation = PlotCancellationRecord(
                id: 'CAN-${DateTime.now().millisecondsSinceEpoch}',
                cancellationId: 'CAN-2025-${100 + DateTime.now().second}',
                bookingNumber: _bookingNoCtrl.text.trim(),
                customerName: 'Priya Patel',
                associateName: 'Dicky Carlo',
                plotNumber: 'Plot #408',
                siteName: 'Green Valley Enclave',
                bookingDate: '10/11/2024',
                cancellationDate: '01/02/2025',
                bookingAmount: 500000,
                refundAmount: double.tryParse(_refundCtrl.text.trim()) ?? 450000,
                reason: _reasonCtrl.text.trim(),
              );

              final success = await PlotCancellationService.cancelPlot(cancellation);
              if (!mounted) return;
              setState(() => _isSaving = false);

              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Plot booking ${_bookingNoCtrl.text} cancelled successfully! Refund #: ${cancellation.cancellationId}'), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
                );
                context.go('/admin/plot/cancel-list');
              }
            },
            child: const Text('Confirm Cancel'),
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
                'Cancel Plot Booking',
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
            const Text('Cancel Plot Booking', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
            const SizedBox(height: 4),
            const Text('Find active plot booking, specify cancellation reason, refund amount, and confirm cancellation', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 16),

            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: Colors.red, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.cancel_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Find Active Plot Booking', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _bookingNoCtrl,
                          decoration: const InputDecoration(labelText: 'Booking Number / Plot No. *', hintText: 'e.g. BK-2025-101', prefixIcon: Icon(Icons.bookmark_outline, color: AppColors.maroon)),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _refundCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Refund Amount (₹) *', hintText: 'e.g. 450000', prefixIcon: Icon(Icons.payments_outlined, color: AppColors.maroon)),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _reasonCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(labelText: 'Cancellation Reason *', hintText: 'Personal financial emergency cancellation request', prefixIcon: Icon(Icons.description_outlined, color: AppColors.maroon)),
                        ),
                        const SizedBox(height: 18),

                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          onPressed: _isSaving ? null : _confirmCancellation,
                          icon: _isSaving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.cancel_outlined, size: 20),
                          label: Text(_isSaving ? 'Processing...' : 'Process Plot Cancellation', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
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
