import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/customer_profile_model.dart';
import '../services/customer_profile_service.dart';
import '../widgets/customer_profile_form_field.dart';

class CustomerUpdateProfileScreen extends StatefulWidget {
  const CustomerUpdateProfileScreen({super.key});

  @override
  State<CustomerUpdateProfileScreen> createState() => _CustomerUpdateProfileScreenState();
}

class _CustomerUpdateProfileScreenState extends State<CustomerUpdateProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _bankBranchController = TextEditingController();
  final _ifscController = TextEditingController();
  final _addressController = TextEditingController();

  CustomerProfileModel _profile = const CustomerProfileModel();
  bool _isLoading = true;
  bool _isSaving = false;
  File? _avatarFile;

  List<TextEditingController> get _all => [
        _firstNameController,
        _lastNameController,
        _mobileController,
        _emailController,
        _addressController,
        _accountNumberController,
        _bankNameController,
        _bankBranchController,
        _ifscController,
      ];

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  @override
  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadProfileData() async {
    setState(() => _isLoading = true);
    try {
      final fetched = await CustomerProfileService.fetchProfile();
      if (!mounted) return;
      setState(() {
        _profile = fetched;
        _firstNameController.text = fetched.firstName;
        _lastNameController.text = fetched.lastName;
        _mobileController.text = fetched.mobile;
        _emailController.text = fetched.email;
        _accountNumberController.text = fetched.accountNumber;
        _bankNameController.text = fetched.bankName;
        _bankBranchController.text = fetched.bankBranch;
        _ifscController.text = fetched.ifsc;
        _addressController.text = fetched.address;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load profile details: $e'), backgroundColor: const Color(0xFFB4232C)),
      );
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final updatedModel = _profile.copyWith(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      mobile: _mobileController.text.trim(),
      email: _emailController.text.trim(),
      accountNumber: _accountNumberController.text.trim(),
      bankName: _bankNameController.text.trim(),
      bankBranch: _bankBranchController.text.trim(),
      ifsc: _ifscController.text.trim(),
      address: _addressController.text.trim(),
    );

    final result = await CustomerProfileService.updateProfile(
      profile: updatedModel,
      avatarFile: _avatarFile,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    final isSuccess = result['success'] == true;
    final message = result['message']?.toString() ?? 'Profile details saved.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? const Color(0xFF2F7D52) : const Color(0xFFB4232C),
      ),
    );

    if (isSuccess) {
      _loadProfileData();
    }
  }

  // ───────── helpers ─────────
  int get _filled => _all.where((c) => c.text.trim().isNotEmpty).length;
  double get _completion => _all.isEmpty ? 0 : _filled / _all.length;

  String get _initials {
    final f = _firstNameController.text.trim();
    final l = _lastNameController.text.trim();
    final s = '${f.isNotEmpty ? f[0] : ''}${l.isNotEmpty ? l[0] : ''}'.toUpperCase();
    return s.isEmpty ? 'C' : s;
  }

  String get _maskedAccount {
    final a = _accountNumberController.text.replaceAll(' ', '');
    if (a.isEmpty) return 'Not added';
    if (a.length <= 4) return a;
    return '•••• ${a.substring(a.length - 4)}';
  }

  void _touch(String _) => setState(() {});

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return CustUi.loader();

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _hero(),
          const SizedBox(height: 14),
          CustUi.tileGrid([
            CustUi.statTile(Icons.pie_chart_rounded, '${(_completion * 100).round()}%', 'PROFILE COMPLETE', CustUi.maroon),
            CustUi.statTile(Icons.fact_check_rounded, '$_filled / ${_all.length}', 'FIELDS FILLED', CustUi.green),
            CustUi.statTile(Icons.account_balance_rounded, _bankNameController.text.trim().isEmpty ? 'Pending' : 'Added', 'BANK DETAILS',
                _bankNameController.text.trim().isEmpty ? CustUi.amber : CustUi.blue),
            CustUi.statTile(Icons.verified_user_rounded, 'Active', 'ACCOUNT STATUS', CustUi.green),
          ]),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, cons) {
            final wide = cons.maxWidth > 820;
            final personal = _personalSection(wide);
            final bank = _bankSection();
            if (!wide) {
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [personal, const SizedBox(height: 14), bank]);
            }
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 6, child: personal),
              const SizedBox(width: 14),
              Expanded(flex: 5, child: bank),
            ]);
          }),
          const SizedBox(height: 18),
          Row(children: [
            CustUi.outlineButton(label: 'Reset', icon: Icons.refresh_rounded, onTap: _isSaving ? null : _loadProfileData),
            const SizedBox(width: 10),
            Expanded(
              child: CustUi.primaryButton(
                label: _isSaving ? 'Saving Changes...' : 'Save Profile Changes',
                icon: Icons.save_rounded,
                busy: _isSaving,
                onTap: _saveProfile,
              ),
            ),
          ]),
          const SizedBox(height: 90),
        ],
      ),
    );
  }

  Widget _hero() {
    final name = _profile.fullName.isNotEmpty ? _profile.fullName : 'Customer';
    final pct = _completion;
    return CustUi.hero(
      tag: 'MY PROFILE • CUSTOMER',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [Color(0xFFF3D58A), CustUi.gold, Color(0xFF9C7A2E)]),
            ),
            child: CircleAvatar(
              radius: 33,
              backgroundColor: CustUi.cream,
              child: Text(_initials, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.maroon)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: const Color(0xFFD9B13E), borderRadius: BorderRadius.circular(8)),
                  child: Text(_profile.customerId.isEmpty ? 'ID -' : _profile.customerId,
                      style: const TextStyle(color: CustUi.deep, fontSize: 11, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: const Color(0xFF2F7D52).withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF8FD6AE).withValues(alpha: 0.6))),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.verified_rounded, size: 12, color: Color(0xFFBFF0D3)),
                    SizedBox(width: 3),
                    Text('Verified', style: TextStyle(color: Color(0xFFE3FAEC), fontSize: 11, fontWeight: FontWeight.w800)),
                  ]),
                ),
              ]),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          CustUi.heroChip(Icons.phone_rounded, _mobileController.text.trim().isEmpty ? 'Mobile not added' : _mobileController.text.trim()),
          CustUi.heroChip(Icons.mail_rounded, _emailController.text.trim().isEmpty ? 'Email not added' : _emailController.text.trim()),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Text('Profile strength', style: TextStyle(color: CustUi.goldLight.withValues(alpha: 0.9), fontSize: 12, fontWeight: FontWeight.w700)),
          const Spacer(),
          Text('${(pct * 100).round()}%', style: const TextStyle(color: Color(0xFFF3C553), fontSize: 12.5, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 8,
            backgroundColor: Colors.white.withValues(alpha: 0.15),
            valueColor: const AlwaysStoppedAnimation(Color(0xFFF3C553)),
          ),
        ),
      ]),
    );
  }

  Widget _personalSection(bool wide) {
    final first = CustomerProfileFormField(
      label: 'First Name',
      controller: _firstNameController,
      prefixIcon: Icons.person_outline,
      onChanged: _touch,
      validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter first name' : null,
    );
    final last = CustomerProfileFormField(
      label: 'Last Name',
      controller: _lastNameController,
      prefixIcon: Icons.person_outline,
      onChanged: _touch,
      validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter last name' : null,
    );
    return CustUi.section(
      icon: Icons.badge_rounded,
      title: 'Personal Information',
      subtitle: 'Naam, contact aur address',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LayoutBuilder(builder: (context, c) {
          if (c.maxWidth < 380) return Column(children: [first, const SizedBox(height: 14), last]);
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: first),
            const SizedBox(width: 12),
            Expanded(child: last),
          ]);
        }),
        const SizedBox(height: 14),
        CustomerProfileFormField(
          label: 'Mobile Number',
          controller: _mobileController,
          prefixIcon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          onChanged: _touch,
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter mobile number' : null,
        ),
        const SizedBox(height: 14),
        CustomerProfileFormField(
          label: 'Email Address',
          controller: _emailController,
          prefixIcon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          onChanged: _touch,
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter email address' : null,
        ),
        const SizedBox(height: 14),
        CustomerProfileFormField(
          label: 'Residential Address',
          controller: _addressController,
          prefixIcon: Icons.home_outlined,
          maxLines: 2,
          onChanged: _touch,
        ),
      ]),
    );
  }

  Widget _bankSection() {
    final branch = CustomerProfileFormField(
      label: 'Bank Branch',
      controller: _bankBranchController,
      prefixIcon: Icons.location_on_outlined,
      onChanged: _touch,
    );
    final ifsc = CustomerProfileFormField(
      label: 'IFSC Code',
      controller: _ifscController,
      prefixIcon: Icons.tag_outlined,
      onChanged: _touch,
    );
    return CustUi.section(
      icon: Icons.account_balance_rounded,
      title: 'Banking & Settlement',
      subtitle: 'Refund / settlement ke liye bank details',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _bankCardPreview(),
        const SizedBox(height: 16),
        CustomerProfileFormField(
          label: 'Account Number',
          controller: _accountNumberController,
          prefixIcon: Icons.credit_card_outlined,
          keyboardType: TextInputType.number,
          onChanged: _touch,
        ),
        const SizedBox(height: 14),
        CustomerProfileFormField(
          label: 'Bank Name',
          controller: _bankNameController,
          prefixIcon: Icons.account_balance_outlined,
          onChanged: _touch,
        ),
        const SizedBox(height: 14),
        LayoutBuilder(builder: (context, c) {
          if (c.maxWidth < 380) return Column(children: [branch, const SizedBox(height: 14), ifsc]);
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: branch),
            const SizedBox(width: 12),
            Expanded(child: ifsc),
          ]);
        }),
      ]),
    );
  }

  /// Chhota "bank card" preview – jo type ho raha hai wahi dikhata hai.
  Widget _bankCardPreview() {
    final bank = _bankNameController.text.trim();
    final ifsc = _ifscController.text.trim();
    final holder = '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}'.trim();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF3A0A10), Color(0xFF6B0F1A), Color(0xFF8B1A2B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CustUi.gold.withValues(alpha: 0.5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.account_balance_rounded, color: Color(0xFFF3D58A), size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(bank.isEmpty ? 'Bank name' : bank,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
          ),
          Container(
            width: 34,
            height: 24,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFF3D58A), Color(0xFFC9A24A)]),
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        ]),
        const SizedBox(height: 18),
        Text(_maskedAccount,
            style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: 2)),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ACCOUNT HOLDER', style: TextStyle(color: CustUi.goldLight.withValues(alpha: 0.7), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
              Text(holder.isEmpty ? '-' : holder.toUpperCase(),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('IFSC', style: TextStyle(color: CustUi.goldLight.withValues(alpha: 0.7), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
            Text(ifsc.isEmpty ? '-' : ifsc.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
          ]),
        ]),
      ]),
    );
  }
}
