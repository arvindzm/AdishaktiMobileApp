import 'package:material_ui/material_ui.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../../core/theme/app_theme.dart';
import '../services/payout_service.dart';

class PayoutRequestScreen extends StatefulWidget {
  const PayoutRequestScreen({super.key});

  @override
  State<PayoutRequestScreen> createState() => _PayoutRequestScreenState();
}

class _PayoutRequestScreenState extends State<PayoutRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();

  double _walletBalance = 18500.00;
  String _selectedMethod = 'Bank Transfer (NEFT/IMPS)';
  String _associateName = '';
  String _loginId = '';

  bool _isSubmitting = false;

  final List<String> _payoutMethods = const [
    'Bank Transfer (NEFT/IMPS)',
    'UPI / Google Pay / PhonePe',
  ];

  @override
  void initState() {
    super.initState();
    _loadUserSession();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadUserSession() async {
    final userId = await SessionStorage.getUserId() ?? '';
    final name = ((await SessionStorage.getUserName()) ?? '').trim();
    // Wallet balance = ledger ka aakhri net balance (jab ledger API ready ho)
    try {
      final ledger = await PayoutService.fetchLedgerHistory();
      if (ledger.isNotEmpty) {
        final bal = double.tryParse(ledger.last.netBalance.replaceAll(RegExp(r'[^0-9.\-]'), ''));
        if (bal != null && mounted) setState(() => _walletBalance = bal);
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      if (name.isNotEmpty) _associateName = name;
      _loginId = userId;
    });
  }

  void _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;

    final reqAmount = double.tryParse(_amountController.text.trim()) ?? 0.0;

    if (reqAmount > _walletBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Requested amount exceeds available balance (₹ ${_walletBalance.toStringAsFixed(2)}).'),
          backgroundColor: const Color(0xFFB4232C),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final result = await PayoutService.submitPayoutRequest(
      amount: reqAmount,
      paymentMode: _selectedMethod,
      bankAccountNo: '30928173645',
      ifscCode: 'SBIN0001234',
    );

    if (!mounted) return;
    final isSuccess = result['success'] == true;
    setState(() {
      _isSubmitting = false;
      // Balance sirf tab kam karo jab request sach me submit hui ho
      if (isSuccess) _walletBalance -= reqAmount;
    });

    final message = result['message']?.toString() ?? 'Payout request processed.';

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(isSuccess ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                color: isSuccess ? const Color(0xFF2F7D52) : const Color(0xFFB4232C), size: 28),
            const SizedBox(width: 10),
            Text(isSuccess ? 'Request Submitted' : 'Request Failed'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            Text('Withdrawal Amount: ₹ ${reqAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('Method: $_selectedMethod'),
            Text('Remaining Wallet Balance: ₹ ${_walletBalance.toStringAsFixed(2)}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _amountController.clear();
            },
            child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Available Wallet Balance Banner Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [Color(0xFF3A0A10), Color(0xFF6B0F1A), Color(0xFFB7832F)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.maroon.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(color: AppColors.gold.withValues(alpha: 0.5), width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Available Wallet Balance',
                          style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '₹ ${_walletBalance.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Session: $_loginId • $_associateName',
                          style: const TextStyle(color: Color(0xFFC9A24A), fontSize: 11.5, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Payout Request Form Card
            Card(
              elevation: 3,
              shadowColor: AppColors.maroon.withValues(alpha: 0.10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.line),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.all(Radius.circular(12))),
                          child: SizedBox(width: 40, height: 40, child: Icon(Icons.payments_outlined, color: AppColors.goldLight, size: 20)),
                        ),
                        SizedBox(width: 4),
                        SizedBox(width: 8),
                        Text(
                          'Request Payout Withdrawal',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 16),

                    // Withdrawal Amount Field
                    const Text('Withdrawal Amount (₹)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        hintText: 'Enter amount (Minimum ₹ 500.00)',
                        prefixIcon: const Icon(Icons.currency_rupee_rounded, color: AppColors.maroon, size: 20),
                        suffixIcon: TextButton(
                          onPressed: () => _amountController.text = _walletBalance.toStringAsFixed(2),
                          child: const Text('MAX', style: TextStyle(color: AppColors.maroon, fontWeight: FontWeight.bold)),
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Please enter withdrawal amount';
                        final val = double.tryParse(v.trim());
                        if (val == null || val <= 0) return 'Enter a valid amount';
                        if (val < 500) return 'Minimum withdrawal amount is ₹ 500.00';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Payout Method Selector
                    const Text('Payment Mode', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedMethod,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.account_balance_outlined, color: AppColors.maroon, size: 20),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: _payoutMethods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                      onChanged: (val) => setState(() => _selectedMethod = val ?? _payoutMethods.first),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Bank Account Summary Card
            Card(
              elevation: 3,
              shadowColor: AppColors.maroon.withValues(alpha: 0.10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.line),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.all(Radius.circular(10))),
                          child: SizedBox(width: 34, height: 34, child: Icon(Icons.verified_user_outlined, color: AppColors.goldLight, size: 17)),
                        ),
                        SizedBox(width: 4),
                        SizedBox(width: 8),
                        Text(
                          'Verified Destination Bank Account',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 12),

                    _bankDetailRow('Account Holder Name', _associateName),
                    _bankDetailRow('Bank Name', 'State Bank of India'),
                    _bankDetailRow('Account Number', '30928173645'),
                    _bankDetailRow('IFSC Code', 'SBIN0001234'),
                    _bankDetailRow('KYC Status', 'Verified & Active', isGreen: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Submit Button
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.maroon,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _isSubmitting ? null : _submitRequest,
              icon: _isSubmitting
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.send_rounded),
              label: Text(
                _isSubmitting ? 'Submitting Request...' : 'Submit Payout Withdrawal Request',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 100), // Bottom padding for floating bottom nav bar
          ],
        ),
      ),
    );
  }

  Widget _bankDetailRow(String label, String value, {bool isGreen = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: isGreen ? const Color(0xFF2F7D52) : AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}
