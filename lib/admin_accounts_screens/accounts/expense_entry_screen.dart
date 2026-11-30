import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class ExpenseEntryScreen extends StatefulWidget {
  const ExpenseEntryScreen({super.key});

  @override
  State<ExpenseEntryScreen> createState() => _ExpenseEntryScreenState();
}

class _ExpenseEntryScreenState extends State<ExpenseEntryScreen> {
  final int _currentNavIndex = 0;
  final _formKey = GlobalKey<FormState>();

  final _loginIdCtrl = TextEditingController(text: 'EMP-1001');
  final _amountCtrl = TextEditingController();
  final _narrationCtrl = TextEditingController();

  final DateTime _txnDate = DateTime.now();
  String _selectedHead = 'Office Maintenance';
  final List<String> _accountHeads = ['Office Maintenance', 'Electricity Expense', 'Legal & Registration', 'Marketing & Ads', 'Site Fuel & Travel'];

  String _selectedPaymentMode = 'RTGS/NEFT';
  final List<String> _paymentModes = ['RTGS/NEFT', 'Cheque', 'Cash', 'UPI'];

  bool _isSaving = false;

  @override
  void dispose() {
    _loginIdCtrl.dispose();
    _amountCtrl.dispose();
    _narrationCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitExpense() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid positive expense amount.'), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
      );
      return;
    }

    setState(() => _isSaving = true);

    final dateStr = '${_txnDate.day}/${_txnDate.month}/${_txnDate.year}';
    final record = ExpenseRecord(
      id: 'EXP-${DateTime.now().millisecondsSinceEpoch}',
      loginId: _loginIdCtrl.text.trim(),
      accountHead: _selectedHead,
      date: dateStr,
      amount: amount,
      paymentMode: _selectedPaymentMode,
      narration: _narrationCtrl.text.trim(),
    );

    final success = await AccountsService.saveExpense(record);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Expense entry of ₹ ${amount.toStringAsFixed(0)} saved successfully!'), backgroundColor: AppColors.maroon, behavior: SnackBarBehavior.floating),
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
              child: Text('New Expense Entry', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text), overflow: TextOverflow.ellipsis),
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
              const Text('New Expense Entry', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
              const SizedBox(height: 4),
              const Text('Record office, site maintenance, and operational expenses in accounting day book', style: TextStyle(fontSize: 12, color: AppColors.muted)),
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
                      child: const Row(children: [Icon(Icons.receipt_long_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Expense Transaction Details', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _loginIdCtrl,
                                  decoration: const InputDecoration(labelText: 'Login ID *', hintText: 'e.g. EMP-1001', prefixIcon: Icon(Icons.badge_outlined, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _selectedHead,
                                  decoration: const InputDecoration(labelText: 'Account Head *', prefixIcon: Icon(Icons.category, color: AppColors.maroon)),
                                  items: _accountHeads.map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
                                  onChanged: (val) {
                                    if (val != null) setState(() => _selectedHead = val);
                                  },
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
                                  decoration: const InputDecoration(labelText: 'Amount (₹) *', hintText: 'e.g. 12500', prefixIcon: Icon(Icons.payments_outlined, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _selectedPaymentMode,
                                  decoration: const InputDecoration(labelText: 'Payment Mode *', prefixIcon: Icon(Icons.payment, color: AppColors.maroon)),
                                  items: _paymentModes.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                                  onChanged: (val) {
                                    if (val != null) setState(() => _selectedPaymentMode = val);
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _narrationCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(labelText: 'Narration / Remarks *', hintText: 'e.g. Monthly electricity bill payment', prefixIcon: Icon(Icons.description_outlined, color: AppColors.maroon)),
                            validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 18),

                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                            onPressed: _isSaving ? null : _submitExpense,
                            icon: _isSaving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.check_circle_rounded, size: 20),
                            label: Text(_isSaving ? 'Saving...' : 'Save Expense Record', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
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
