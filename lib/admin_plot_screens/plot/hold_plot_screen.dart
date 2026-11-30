import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_plot_models/plot_hold_model.dart';
import '../../admin_plot_services/plot_hold_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class HoldPlotScreen extends StatefulWidget {
  const HoldPlotScreen({super.key});

  @override
  State<HoldPlotScreen> createState() => _HoldPlotScreenState();
}

class _HoldPlotScreenState extends State<HoldPlotScreen> {
  final int _currentNavIndex = 1;
  final _formKey = GlobalKey<FormState>();

  final _plotNoCtrl = TextEditingController(text: 'Plot #103');
  final _amountCtrl = TextEditingController(text: '25000');
  final _customerNameCtrl = TextEditingController(text: 'Anil Sharma');
  final _mobileCtrl = TextEditingController(text: '9811223344');
  final _remarkCtrl = TextEditingController(text: 'Customer requested 2 weeks hold for bank loan sanction.');

  final DateTime _fromDate = DateTime.now();
  final DateTime _toDate = DateTime.now().add(const Duration(days: 14));

  bool _isSaving = false;

  @override
  void dispose() {
    _plotNoCtrl.dispose();
    _amountCtrl.dispose();
    _customerNameCtrl.dispose();
    _mobileCtrl.dispose();
    _remarkCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitHoldPlot() async {
    if (!_formKey.currentState!.validate()) return;

    final amt = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid hold amount.'), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
      );
      return;
    }

    setState(() => _isSaving = true);

    final hold = PlotHoldRecord(
      id: 'HLD-${DateTime.now().millisecondsSinceEpoch}',
      holdId: 'HLD-2025-${100 + DateTime.now().second}',
      siteName: 'Green Valley Enclave',
      sectorName: 'Sector A',
      blockName: 'Block 1',
      plotNumber: _plotNoCtrl.text.trim(),
      holdAmount: amt,
      holdFromDate: '${_fromDate.day}/${_fromDate.month}/${_fromDate.year}',
      holdToDate: '${_toDate.day}/${_toDate.month}/${_toDate.year}',
      customerName: _customerNameCtrl.text.trim(),
      mobileNumber: _mobileCtrl.text.trim(),
      remark: _remarkCtrl.text.trim(),
      status: 'Active Hold',
    );

    final success = await PlotHoldService.createHold(hold);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Plot "${hold.plotNumber}" placed on Hold! Hold ID: ${hold.holdId}'), backgroundColor: AppColors.maroon, behavior: SnackBarBehavior.floating),
      );
      context.go('/admin/plot/hold-list');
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
                'Hold Plot',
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
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const Text('Hold Plot Entry', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
              const SizedBox(height: 4),
              const Text('Temporarily hold plot inventory for customer loan processing or token booking', style: TextStyle(fontSize: 12, color: AppColors.muted)),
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
                      child: const Row(children: [Icon(Icons.front_hand_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Select Plot & Customer Info', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: TextFormField(controller: _plotNoCtrl, decoration: const InputDecoration(labelText: 'Plot Number *', prefixIcon: Icon(Icons.numbers, color: AppColors.maroon)), validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null)),
                              const SizedBox(width: 10),
                              Expanded(child: TextFormField(controller: _amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Hold Amount (₹) *', prefixIcon: Icon(Icons.payments_outlined, color: AppColors.maroon)), validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null)),
                            ],
                          ),
                          const SizedBox(height: 12),

                          Row(
                            children: [
                              Expanded(child: TextFormField(controller: _customerNameCtrl, decoration: const InputDecoration(labelText: 'Customer Name *', prefixIcon: Icon(Icons.person, color: AppColors.maroon)), validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null)),
                              const SizedBox(width: 10),
                              Expanded(child: TextFormField(controller: _mobileCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Mobile Number *', prefixIcon: Icon(Icons.phone_outlined, color: AppColors.maroon)), validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null)),
                            ],
                          ),
                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _remarkCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(labelText: 'Internal Remark / Note *', hintText: 'Reason for placing plot on hold', prefixIcon: Icon(Icons.description_outlined, color: AppColors.maroon)),
                            validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 18),

                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                            onPressed: _isSaving ? null : _submitHoldPlot,
                            icon: _isSaving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.check_circle_rounded, size: 20),
                            label: Text(_isSaving ? 'Processing...' : 'Confirm Hold Plot', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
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
      ),
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}
