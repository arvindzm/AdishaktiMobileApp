import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../admin_investor_models/investor_model.dart';
import '../../admin_investor_services/investor_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class InvestorRegistrationScreen extends StatefulWidget {
  const InvestorRegistrationScreen({super.key});

  @override
  State<InvestorRegistrationScreen> createState() => _InvestorRegistrationScreenState();
}

class _InvestorRegistrationScreenState extends State<InvestorRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final int _currentNavIndex = 0;

  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _percentageCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  String _selectedInvestorType = 'Individual';
  final List<String> _investorTypes = ['Individual', 'Institutional', 'Corporate', 'Partner'];

  String _selectedInterestType = 'Fixed Monthly';
  final List<String> _interestTypes = ['Fixed Monthly', 'Compound Annual', 'Profit Sharing', 'Equity'];

  bool _isSaving = false;

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _companyCtrl.dispose();
    _mobileCtrl.dispose();
    _emailCtrl.dispose();
    _percentageCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitInvestorRegistration() async {
    if (!_formKey.currentState!.validate()) return;

    final mobile = _mobileCtrl.text.trim().replaceAll(RegExp(r'\D'), '');
    if (mobile.length < 10) {
      _showSnackBar('Please enter a valid 10-digit mobile number.', isError: true);
      return;
    }

    final email = _emailCtrl.text.trim();
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      _showSnackBar('Please enter a valid email address.', isError: true);
      return;
    }

    final percentage = double.tryParse(_percentageCtrl.text.trim()) ?? 0.0;
    if (percentage <= 0 || percentage > 100) {
      _showSnackBar('Please enter a valid investor percentage between 0.1% and 100%.', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    final record = InvestorRecord(
      id: 'INV-${DateTime.now().millisecondsSinceEpoch}',
      investorId: 'INV-${1000 + DateTime.now().second * 10}',
      firstName: _firstNameCtrl.text.trim(),
      lastName: _lastNameCtrl.text.trim(),
      companyName: _companyCtrl.text.trim(),
      investorType: _selectedInvestorType,
      interestType: _selectedInterestType,
      mobile: mobile,
      email: email,
      investorPercentage: percentage,
      address: _addressCtrl.text.trim(),
      joiningDate: '01/02/2025',
      status: 'Active',
    );

    final success = await InvestorService.registerInvestor(record);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      _showSnackBar('Investor "${record.displayName}" registered successfully! ID: ${record.investorId}');
      _resetForm(showConfirmation: false);
    } else {
      _showSnackBar('Failed to register investor. Please try again.', isError: true);
    }
  }

  void _resetForm({bool showConfirmation = true}) {
    if (showConfirmation) {
      showDialog(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Reset Registration Form?'),
          content: const Text('All filled investor information will be cleared.'),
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
    _firstNameCtrl.clear();
    _lastNameCtrl.clear();
    _companyCtrl.clear();
    _mobileCtrl.clear();
    _emailCtrl.clear();
    _percentageCtrl.clear();
    _addressCtrl.clear();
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
                'Investor Registration',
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
                'Investor Registration',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
              ),
              const SizedBox(height: 4),
              const Text(
                'Register new individual or corporate project investors & equity shares',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              const SizedBox(height: 16),

              // 1. Section 1: Personal & Company Details (Maroon Header)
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
                          Icon(Icons.trending_up_rounded, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Personal & Company Details',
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
                                  controller: _firstNameCtrl,
                                  decoration: const InputDecoration(labelText: 'First Name *', hintText: 'e.g. Vikramaditya', prefixIcon: Icon(Icons.person, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _lastNameCtrl,
                                  decoration: const InputDecoration(labelText: 'Last Name', hintText: 'e.g. Singhania', prefixIcon: Icon(Icons.person_outline, color: AppColors.maroon)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _companyCtrl,
                            decoration: const InputDecoration(labelText: 'Company / Fund Name', hintText: 'e.g. Singhania Capital Holdings', prefixIcon: Icon(Icons.business_outlined, color: AppColors.maroon)),
                          ),
                          const SizedBox(height: 12),

                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _selectedInvestorType,
                                  decoration: const InputDecoration(labelText: 'Investor Type *', prefixIcon: Icon(Icons.category, color: AppColors.maroon)),
                                  items: _investorTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                                  onChanged: (val) {
                                    if (val != null) setState(() => _selectedInvestorType = val);
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _selectedInterestType,
                                  decoration: const InputDecoration(labelText: 'Interest Type *', prefixIcon: Icon(Icons.percent_outlined, color: AppColors.maroon)),
                                  items: _interestTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                                  onChanged: (val) {
                                    if (val != null) setState(() => _selectedInterestType = val);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 2. Section 2: Investment & Contact Details (Gold Header)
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
                          Icon(Icons.contacts_outlined, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Investment & Contact Details',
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
                                  controller: _mobileCtrl,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(labelText: 'Mobile Number *', hintText: '9876543210', prefixIcon: Icon(Icons.phone_outlined, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _emailCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: const InputDecoration(labelText: 'Email Address *', hintText: 'investor@example.com', prefixIcon: Icon(Icons.email_outlined, color: AppColors.maroon)),
                                  validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _percentageCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Investor Percentage (%) *', hintText: 'e.g. 15.0', prefixIcon: Icon(Icons.pie_chart_outline, color: AppColors.maroon)),
                            validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _addressCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(labelText: 'Full Address *', hintText: 'Tower A, Financial District, Sector 4', prefixIcon: Icon(Icons.location_on_outlined, color: AppColors.maroon)),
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
                      onPressed: _isSaving ? null : _submitInvestorRegistration,
                      icon: _isSaving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.check_circle_rounded, size: 20),
                      label: Text(
                        _isSaving ? 'Saving...' : 'Save Investor',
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
