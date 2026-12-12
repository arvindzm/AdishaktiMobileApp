import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../admin_kisan_models/kisan_model.dart';
import '../../admin_kisan_services/kisan_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class KisanRegistrationScreen extends StatefulWidget {
  const KisanRegistrationScreen({super.key});

  @override
  State<KisanRegistrationScreen> createState() => _KisanRegistrationScreenState();
}

class _KisanRegistrationScreenState extends State<KisanRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final int _currentNavIndex = 0;

  final _khasraNoCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _rateCtrl = TextEditingController();
  final _totalAmountCtrl = TextEditingController();
  final _paidAmountCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  final _narrationCtrl = TextEditingController();
  final _txnNoCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();
  final _bankBranchCtrl = TextEditingController();

  DateTime _paymentDate = DateTime.now();
  DateTime _txnDate = DateTime.now();
  String _selectedPaymentMode = 'RTGS/NEFT';
  final List<String> _paymentModes = ['RTGS/NEFT', 'Cheque', 'Cash', 'UPI'];

  bool _isSaving = false;

  @override
  void dispose() {
    _khasraNoCtrl.dispose();
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _areaCtrl.dispose();
    _rateCtrl.dispose();
    _totalAmountCtrl.dispose();
    _paidAmountCtrl.dispose();
    _balanceCtrl.dispose();
    _narrationCtrl.dispose();
    _txnNoCtrl.dispose();
    _bankNameCtrl.dispose();
    _bankBranchCtrl.dispose();
    super.dispose();
  }

  void _calculateFinancials() {
    final area = double.tryParse(_areaCtrl.text.trim()) ?? 0.0;
    final rate = double.tryParse(_rateCtrl.text.trim()) ?? 0.0;
    final paid = double.tryParse(_paidAmountCtrl.text.trim()) ?? 0.0;

    final total = area * rate;
    final balance = total - paid;

    _totalAmountCtrl.text = total > 0 ? '₹ ${total.toStringAsFixed(0)}' : '';
    _balanceCtrl.text = balance >= 0 ? '₹ ${balance.toStringAsFixed(0)}' : '';
  }

  Future<void> _submitKisanRegistration() async {
    if (!_formKey.currentState!.validate()) return;

    final area = double.tryParse(_areaCtrl.text.trim()) ?? 0.0;
    final rate = double.tryParse(_rateCtrl.text.trim()) ?? 0.0;
    final paid = double.tryParse(_paidAmountCtrl.text.trim()) ?? 0.0;

    if (area <= 0 || rate <= 0) {
      _showSnackBar('Please enter valid numeric values for Area and Rate.', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    final payDateStr = '${_paymentDate.day}/${_paymentDate.month}/${_paymentDate.year}';
    final txnDateStr = '${_txnDate.day}/${_txnDate.month}/${_txnDate.year}';

    final record = KisanRecord(
      id: 'KSN-${DateTime.now().millisecondsSinceEpoch}',
      kisanCode: 'KSN-${1000 + DateTime.now().second * 10}',
      name: _nameCtrl.text.trim(),
      khasraNo: _khasraNoCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      areaSqFt: area,
      ratePerSqFt: rate,
      paidAmount: paid,
      narration: _narrationCtrl.text.trim(),
      paymentDate: payDateStr,
      paymentMode: _selectedPaymentMode,
      transactionNo: _txnNoCtrl.text.trim(),
      transactionDate: txnDateStr,
      bankName: _bankNameCtrl.text.trim(),
      bankBranch: _bankBranchCtrl.text.trim(),
      status: 'Active',
    );

    final success = await KisanService.registerKisan(record);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      _showSnackBar('Kisan "${record.name}" registered successfully! Code: ${record.kisanCode}');
      _resetForm(showConfirmation: false);
    } else {
      _showSnackBar('Failed to register Kisan. Please try again.', isError: true);
    }
  }

  void _resetForm({bool showConfirmation = true}) {
    if (showConfirmation) {
      showDialog(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Reset Registration Form?'),
          content: const Text('All filled Kisan land and payment details will be cleared.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(dialogCtx);
                _clearControllers();
              },
              child: const Text('Reset'),
            ),
          ],
        ),
      );
    } else {
      _clearControllers();
    }
  }

  void _clearControllers() {
    _khasraNoCtrl.clear();
    _nameCtrl.clear();
    _addressCtrl.clear();
    _areaCtrl.clear();
    _rateCtrl.clear();
    _totalAmountCtrl.clear();
    _paidAmountCtrl.clear();
    _balanceCtrl.clear();
    _narrationCtrl.clear();
    _txnNoCtrl.clear();
    _bankNameCtrl.clear();
    _bankBranchCtrl.clear();
  }

  Future<void> _pickDate(bool isPayment) async {
    final initial = isPayment ? _paymentDate : _txnDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.maroon),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isPayment) {
          _paymentDate = picked;
        } else {
          _txnDate = picked;
        }
      });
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
        leading: Builder(
          builder: (builderContext) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.text, size: 28),
            onPressed: () => Scaffold.of(builderContext).openDrawer(),
          ),
        ),
        title: Row(
          children: [
            Image.asset(
              AppAssets.logo,
              height: 40,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.home_work_rounded,
                color: AppColors.maroon,
                size: 28,
              ),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Kisan Registration',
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
              // Page Heading
              const Text(
                'Kisan Registration',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
              ),
              const SizedBox(height: 4),
              const Text(
                'Register land acquisition details, Khasra numbers, and initial payment agreements',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              const SizedBox(height: 16),

              // 1. Section 1: Kisan & Land Details (Maroon Header)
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
                          Icon(Icons.agriculture_outlined, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Kisan & Land Details',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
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
                                  controller: _khasraNoCtrl,
                                  decoration: const InputDecoration(labelText: 'Khasra No. *', hintText: 'e.g. Khasra #142/1', prefixIcon: Icon(Icons.grid_4x4, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _nameCtrl,
                                  decoration: const InputDecoration(labelText: 'Kisan Name *', hintText: 'e.g. Rameshwar Singh', prefixIcon: Icon(Icons.person, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _addressCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(labelText: 'Full Address *', hintText: 'Village Sector 4, Main Highway, City', prefixIcon: Icon(Icons.location_on_outlined, color: AppColors.maroon)),
                            validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 12),

                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _areaCtrl,
                                  keyboardType: TextInputType.number,
                                  onChanged: (_) => setState(_calculateFinancials),
                                  decoration: const InputDecoration(labelText: 'Area (Sq.ft.) *', hintText: 'e.g. 12000', prefixIcon: Icon(Icons.aspect_ratio, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _rateCtrl,
                                  keyboardType: TextInputType.number,
                                  onChanged: (_) => setState(_calculateFinancials),
                                  decoration: const InputDecoration(labelText: 'Rate (₹ / Sq.ft.) *', hintText: 'e.g. 450', prefixIcon: Icon(Icons.payments_outlined, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _totalAmountCtrl,
                            readOnly: true,
                            decoration: const InputDecoration(
                              labelText: 'Total Amount (₹) [Auto-Calculated]',
                              hintText: 'Area x Rate',
                              prefixIcon: Icon(Icons.account_balance_wallet, color: AppColors.maroon),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 2. Section 2: Payment & Financial Details (Gold Header)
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
                        color: AppColors.gold,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.monetization_on_outlined, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Payment & Financial Details',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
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
                                  controller: _paidAmountCtrl,
                                  keyboardType: TextInputType.number,
                                  onChanged: (_) => setState(_calculateFinancials),
                                  decoration: const InputDecoration(labelText: 'Paid Amount (₹) *', hintText: 'e.g. 2000000', prefixIcon: Icon(Icons.price_check, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _balanceCtrl,
                                  readOnly: true,
                                  decoration: const InputDecoration(labelText: 'Balance (₹) [Auto]', hintText: 'Total - Paid', prefixIcon: Icon(Icons.account_balance, color: AppColors.maroon)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () => _pickDate(true),
                                  child: InputDecorator(
                                    decoration: const InputDecoration(labelText: 'Payment Date *', prefixIcon: Icon(Icons.calendar_today_outlined, color: AppColors.maroon)),
                                    child: Text('${_paymentDate.day}/${_paymentDate.month}/${_paymentDate.year}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ),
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
                                  controller: _txnNoCtrl,
                                  decoration: const InputDecoration(labelText: 'Cheque / Txn No.', hintText: 'e.g. RTGS98112233', prefixIcon: Icon(Icons.receipt, color: AppColors.maroon)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: InkWell(
                                  onTap: () => _pickDate(false),
                                  child: InputDecorator(
                                    decoration: const InputDecoration(labelText: 'Txn Date', prefixIcon: Icon(Icons.event, color: AppColors.maroon)),
                                    child: Text('${_txnDate.day}/${_txnDate.month}/${_txnDate.year}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ),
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
                                  controller: _bankBranchCtrl,
                                  decoration: const InputDecoration(labelText: 'Bank Branch', hintText: 'e.g. Main Branch', prefixIcon: Icon(Icons.location_city, color: AppColors.maroon)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _narrationCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(labelText: 'Narration *', hintText: 'Initial agreement advance for land acquisition', prefixIcon: Icon(Icons.description_outlined, color: AppColors.maroon)),
                            validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Actions
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => _resetForm(showConfirmation: true),
                      child: const Text('Reset Form', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.maroon,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isSaving ? null : _submitKisanRegistration,
                      icon: _isSaving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.check_circle_rounded, size: 20),
                      label: Text(
                        _isSaving ? 'Saving...' : 'Save Kisan Registration',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                  ),
                ],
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
