import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_plot_models/plot_registry_model.dart';
import '../../admin_plot_services/plot_registry_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class PlotRegistryScreen extends StatefulWidget {
  const PlotRegistryScreen({super.key});

  @override
  State<PlotRegistryScreen> createState() => _PlotRegistryScreenState();
}

class _PlotRegistryScreenState extends State<PlotRegistryScreen> {
  final int _currentNavIndex = 1;
  final _formKey = GlobalKey<FormState>();

  final _plotNoCtrl = TextEditingController(text: 'Plot #102');
  final _customerNameCtrl = TextEditingController(text: 'Rajesh Kumar');
  final _amountCtrl = TextEditingController(text: '1500000');
  final _stampDutyCtrl = TextEditingController(text: '105000');
  final _officeCtrl = TextEditingController(text: 'Sub-Registrar Office, District HQ');

  final DateTime _registryDate = DateTime.now();
  bool _isSaving = false;

  @override
  void dispose() {
    _plotNoCtrl.dispose();
    _customerNameCtrl.dispose();
    _amountCtrl.dispose();
    _stampDutyCtrl.dispose();
    _officeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitRegistry() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final record = PlotRegistryRecord(
      id: 'REG-${DateTime.now().millisecondsSinceEpoch}',
      registryId: 'REG-2025-${100 + DateTime.now().second}',
      plotNumber: _plotNoCtrl.text.trim(),
      customerName: _customerNameCtrl.text.trim(),
      customerId: 'CUST-1001',
      projectName: 'Green Valley Enclave',
      sectorBlock: 'Sector A, Block 1',
      registryDate: '${_registryDate.day}/${_registryDate.month}/${_registryDate.year}',
      registryAmount: double.tryParse(_amountCtrl.text.trim()) ?? 1500000,
      stampDutyAmount: double.tryParse(_stampDutyCtrl.text.trim()) ?? 105000,
      registryOffice: _officeCtrl.text.trim(),
      status: 'Completed',
    );

    final success = await PlotRegistryService.registerPlot(record);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Plot "${record.plotNumber}" registered successfully! Registry ID: ${record.registryId}'),
          backgroundColor: AppColors.maroon,
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.go('/admin/plot/registry-list');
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
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.text, size: 28),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Row(
          children: [
            Image.asset(
              AppAssets.logo,
              height: 40,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(Icons.home_work_rounded, color: AppColors.maroon, size: 28),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Plot Registry',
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
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const Text('Process Plot Registry', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
              const SizedBox(height: 4),
              const Text('Record official plot registry, stamp duty charges, and registry office authorization', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 16),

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
                          Icon(Icons.draw_outlined, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text('Plot Registry Information', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _plotNoCtrl,
                                  decoration: const InputDecoration(labelText: 'Plot Number *', prefixIcon: Icon(Icons.numbers, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _customerNameCtrl,
                                  decoration: const InputDecoration(labelText: 'Customer Name *', prefixIcon: Icon(Icons.person, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _amountCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(labelText: 'Registry Amount (₹) *', prefixIcon: Icon(Icons.payments_outlined, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _stampDutyCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(labelText: 'Stamp Duty (₹)', prefixIcon: Icon(Icons.receipt, color: AppColors.maroon)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _officeCtrl,
                            decoration: const InputDecoration(labelText: 'Registry Office Location *', hintText: 'Sub-Registrar Office, District HQ', prefixIcon: Icon(Icons.location_city, color: AppColors.maroon)),
                            validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 18),

                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.maroon,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 48),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _isSaving ? null : _submitRegistry,
                            icon: _isSaving
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Icon(Icons.check_circle_rounded, size: 20),
                            label: Text(_isSaving ? 'Processing...' : 'Confirm Plot Registry', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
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
