import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class AdvancePaymentScreen extends StatefulWidget {
  const AdvancePaymentScreen({super.key});

  @override
  State<AdvancePaymentScreen> createState() => _AdvancePaymentScreenState();
}

class _AdvancePaymentScreenState extends State<AdvancePaymentScreen> {
  final int _currentNavIndex = 0;
  final _formKey = GlobalKey<FormState>();

  final _memberIdCtrl = TextEditingController(text: 'AS-10201');
  final _amountCtrl = TextEditingController();
  final _narrationCtrl = TextEditingController();
  final _bankTxnNoCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();
  final _bankBranchCtrl = TextEditingController();

  final DateTime _paymentDate = DateTime.now();
  String _selectedPaymentMode = 'RTGS/NEFT';
  final List<String> _paymentModes = ['RTGS/NEFT', 'Cheque', 'Cash', 'UPI'];

  bool _isSearching = false;
  bool _isSaving = false;
  MemberDetails? _memberInfo;

  @override
  void initState() {
    super.initState();
    _lookupMember();
  }

  @override
  void dispose() {
    _memberIdCtrl.dispose();
    _amountCtrl.dispose();
    _narrationCtrl.dispose();
    _bankTxnNoCtrl.dispose();
    _bankNameCtrl.dispose();
    _bankBranchCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookupMember() async {
    final code = _memberIdCtrl.text.trim();
    if (code.isEmpty) return;

    setState(() => _isSearching = true);
    final details = await AccountsService.fetchMemberDetails(code);
    if (!mounted) return;
    setState(() {
      _isSearching = false;
      _memberInfo = details;
    });
  }

  Future<void> _submitAdvancePayment() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    if (amount <= 0) {
      _showSnackBar('Please enter a valid positive advance payment amount.', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    final payDateStr = '${_paymentDate.day}/${_paymentDate.month}/${_paymentDate.year}';
    final record = AdvancePaymentRecord(
      paymentDate: payDateStr,
      memberDetails: '${_memberInfo?.memberName ?? 'Member'} (${_memberIdCtrl.text.trim()})',
      amount: amount,
      paymentMode: _selectedPaymentMode,
      referenceBank: '${_bankNameCtrl.text.trim().isNotEmpty ? _bankNameCtrl.text.trim() : 'SBI'} (${_bankTxnNoCtrl.text.trim().isNotEmpty ? _bankTxnNoCtrl.text.trim() : 'Ref #981023'})',
      description: _narrationCtrl.text.trim(),
      status: 'Completed',
    );

    final success = await AccountsService.submitAdvancePayment(record);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      _showSnackBar('Advance payment of ₹ ${amount.toStringAsFixed(0)} submitted successfully!');
      _amountCtrl.clear();
      _narrationCtrl.clear();
      _bankTxnNoCtrl.clear();
      _bankNameCtrl.clear();
      _bankBranchCtrl.clear();
    } else {
      _showSnackBar('Failed to submit advance payment. Please try again.', isError: true);
    }
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : AppColors.maroon,
        behavior: SnackBarBehavior.floating,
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
              child: Text('Advance Payment Processing', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text), overflow: TextOverflow.ellipsis),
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
              const Text('Advance Payment Processing', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
              const SizedBox(height: 4),
              const Text('Lookup member details and process advance payments with bank reference tracking', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 16),

              // Two Column Member Summary Card
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Member Lookup Card
                  Expanded(
                    child: Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Member Lookup', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.maroon)),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _memberIdCtrl,
                                    decoration: const InputDecoration(labelText: 'Member Login ID *', hintText: 'e.g. AS-10201', prefixIcon: Icon(Icons.badge_outlined, color: AppColors.maroon)),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                  onPressed: _lookupMember,
                                  child: _isSearching ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Search'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (_memberInfo != null) ...[
                              CircleAvatar(radius: 28, backgroundColor: AppColors.cream, child: Text(_memberInfo!.memberName.substring(0, 2).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon, fontSize: 18))),
                              const SizedBox(height: 8),
                              Text(_memberInfo!.memberName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              Text('Code: ${_memberInfo!.memberId}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Quick Info Summary
                  if (_memberInfo != null)
                    Expanded(
                      child: Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Banking & KYC Info', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.maroon)),
                              const SizedBox(height: 8),
                              Text('Bank: ${_memberInfo!.bankName}', style: const TextStyle(fontSize: 12)),
                              Text('Acc No: ${_memberInfo!.accountNumber}', style: const TextStyle(fontSize: 12)),
                              Text('IFSC: ${_memberInfo!.ifscCode}', style: const TextStyle(fontSize: 12)),
                              Text('PAN: ${_memberInfo!.panNo}', style: const TextStyle(fontSize: 12)),
                              Text('Aadhaar: ${_memberInfo!.aadhaarNo}', style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),

              // Payment Entry Card
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: const BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                      child: const Row(children: [Icon(Icons.payment_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Advance Payment Details', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _amountCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(labelText: 'Advance Amount (₹) *', hintText: 'e.g. 25000', prefixIcon: Icon(Icons.payments_outlined, color: AppColors.maroon)),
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

                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _bankNameCtrl,
                                  decoration: const InputDecoration(labelText: 'Bank Name', hintText: 'e.g. State Bank of India', prefixIcon: Icon(Icons.account_balance, color: AppColors.maroon)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _bankTxnNoCtrl,
                                  decoration: const InputDecoration(labelText: 'Txn / Cheque No.', hintText: 'e.g. Ref #981023', prefixIcon: Icon(Icons.receipt, color: AppColors.maroon)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _narrationCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(labelText: 'Narration / Description *', hintText: 'Site travel and client meeting advance', prefixIcon: Icon(Icons.description_outlined, color: AppColors.maroon)),
                            validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 18),

                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                            onPressed: _isSaving ? null : _submitAdvancePayment,
                            icon: _isSaving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.check_circle_rounded, size: 20),
                            label: Text(_isSaving ? 'Submitting...' : 'Submit Advance Payment', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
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
