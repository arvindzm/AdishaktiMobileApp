import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class CreditOtherIncomeScreen extends StatefulWidget {
  const CreditOtherIncomeScreen({super.key});

  @override
  State<CreditOtherIncomeScreen> createState() => _CreditOtherIncomeScreenState();
}

class _CreditOtherIncomeScreenState extends State<CreditOtherIncomeScreen> {
  final int _currentNavIndex = 0;
  final _formKey = GlobalKey<FormState>();

  final _associateIdCtrl = TextEditingController(text: 'AS-10201');
  final _amountCtrl = TextEditingController();
  final _narrationCtrl = TextEditingController();

  final DateTime _txnDate = DateTime.now();
  bool _isSaving = false;

  @override
  void dispose() {
    _associateIdCtrl.dispose();
    _amountCtrl.dispose();
    _narrationCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitCreditIncome() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid positive income credit amount.'), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
      );
      return;
    }

    setState(() => _isSaving = true);

    final dateStr = '${_txnDate.day}/${_txnDate.month}/${_txnDate.year}';
    final record = OtherIncomeRecord(
      id: 'INC-${DateTime.now().millisecondsSinceEpoch}',
      associateId: _associateIdCtrl.text.trim(),
      amount: amount,
      date: dateStr,
      narration: _narrationCtrl.text.trim(),
    );

    final success = await AccountsService.saveOtherIncome(record);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Miscellaneous income of ₹ ${amount.toStringAsFixed(0)} credited successfully!'), backgroundColor: Colors.green, behavior: SnackBarBehavior.floating),
      );
      _amountCtrl.clear();
      _narrationCtrl.clear();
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
              child: Text('Credit Other Income', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text), overflow: TextOverflow.ellipsis),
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
              const Text('Credit Other Income', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
              const SizedBox(height: 4),
              const Text('Credit miscellaneous company income, plot transfer fees, and extra service charges', style: TextStyle(fontSize: 12, color: AppColors.muted)),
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
                      child: const Row(children: [Icon(Icons.add_card_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Deposit Miscellaneous Income', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _associateIdCtrl,
                                  decoration: const InputDecoration(labelText: 'Associate / Member ID *', hintText: 'e.g. AS-10201', prefixIcon: Icon(Icons.badge_outlined, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _amountCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(labelText: 'Credit Amount (₹) *', hintText: 'e.g. 5000', prefixIcon: Icon(Icons.payments_outlined, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _narrationCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(labelText: 'Remark / Narration', hintText: 'e.g. Plot transfer fee receipt', prefixIcon: Icon(Icons.description_outlined, color: AppColors.maroon)),
                          ),
                          const SizedBox(height: 18),

                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                            onPressed: _isSaving ? null : _submitCreditIncome,
                            icon: _isSaving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.check_circle_rounded, size: 20),
                            label: Text(_isSaving ? 'Processing...' : 'Credit Income Now', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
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
