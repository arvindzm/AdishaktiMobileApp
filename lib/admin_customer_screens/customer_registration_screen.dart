import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../admin_customer_models/customer_model.dart';
import '../admin_customer_services/customer_service.dart';
import '../core/constants/app_assets.dart';
import '../core/theme/app_theme.dart';
import '../features/admin/common/widgets/admin_drawer.dart';

class CustomerRegistrationScreen extends StatefulWidget {
  const CustomerRegistrationScreen({super.key});

  @override
  State<CustomerRegistrationScreen> createState() => _CustomerRegistrationScreenState();
}

class _CustomerRegistrationScreenState extends State<CustomerRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final int _currentNavIndex = 3;

  final _associateCodeCtrl = TextEditingController(); // empty: admin types the code
  final _associateNameCtrl = TextEditingController();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _panCtrl = TextEditingController();
  final _relationNameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  String _selectedRelation = 'Father';
  final List<String> _relations = ['Father', 'Husband', 'Son', 'Daughter', 'Wife', 'Mother'];

  bool _isVerifyingAssociate = false;
  bool _isAssociateVerified = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _verifyDebounce?.cancel();
    _associateCodeCtrl.dispose();
    _associateNameCtrl.dispose();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _mobileCtrl.dispose();
    _emailCtrl.dispose();
    _panCtrl.dispose();
    _relationNameCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifyAssociate({bool silent = false}) async {
    _verifyDebounce?.cancel();
    final code = _associateCodeCtrl.text.trim().toUpperCase();
    if (code.isEmpty) {
      if (!silent) _showSnackBar('Please enter an Associate Code to verify.', isError: true);
      return;
    }
    if (_isAssociateVerified && _verifiedCode == code) return;

    setState(() {
      _isVerifyingAssociate = true;
      _associateError = null;
    });
    final ref = await CustomerService.verifyAssociateCode(code);
    if (!mounted) return;
    // user changed the code while we were checking -> ignore this old answer
    if (_associateCodeCtrl.text.trim().toUpperCase() != code) {
      setState(() => _isVerifyingAssociate = false);
      return;
    }

    setState(() {
      _isVerifyingAssociate = false;
      if (ref != null && ref.isVerified && ref.associateName.isNotEmpty) {
        _associateNameCtrl.text = ref.associateName;
        _verifiedCode = code;
        _isAssociateVerified = true;
        _associateError = null;
      } else {
        _associateNameCtrl.clear();
        _verifiedCode = '';
        _isAssociateVerified = false;
        _associateError = 'No associate found with code "$code". Please check the code.';
      }
    });
    if (!silent) {
      _showSnackBar(
        _isAssociateVerified ? 'Associate verified: ${_associateNameCtrl.text}' : _associateError!,
        isError: !_isAssociateVerified,
      );
    }
  }

  Future<void> _submitCustomerRegistration() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_isAssociateVerified || _associateNameCtrl.text.trim().isEmpty) {
      _showSnackBar('Invalid Associate ID. Please enter and verify a valid ID from Associate List before proceeding.', isError: true);
      return;
    }

    final fName = _firstNameCtrl.text.trim();
    final mobile = _mobileCtrl.text.trim().replaceAll(RegExp(r'\D'), '');

    if (mobile.length != 10) {
      _showSnackBar('Please enter a valid 10-digit Indian mobile number.', isError: true);
      return;
    }

    final email = _emailCtrl.text.trim();
    if (email.isNotEmpty && !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      _showSnackBar('Please enter a valid email address.', isError: true);
      return;
    }

    final pan = _panCtrl.text.trim().toUpperCase();
    if (pan.isNotEmpty && !RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]{1}$').hasMatch(pan)) {
      _showSnackBar('Please enter a valid 10-character PAN number (e.g. ABCDE1234F).', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    final result = await CustomerService.registerCustomer(
      associateCode: _associateCodeCtrl.text.trim(),
      firstName: fName,
      lastName: _lastNameCtrl.text.trim(),
      mobileNo: mobile,
      email: email,
      pan: pan,
      relation: _selectedRelation,
      relationName: _relationNameCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    final isSuccess = result['success'] == true;
    final message = result['message']?.toString() ?? 'Registration failed.';
    final CustomerRecord? newRecord = result['customer'];

    if (isSuccess) {
      _clearControllers();

      showDialog(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Color(0xFF2F7D52), size: 28),
              SizedBox(width: 10),
              Text('Registration Successful'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              if (newRecord != null) ...[
                Text('Customer Code: ${newRecord.customerCode.isNotEmpty ? newRecord.customerCode : newRecord.customerId}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon)),
                Text('Customer Name: ${newRecord.fullName}'),
                Text('Mobile No: ${newRecord.mobile}'),
                if (newRecord.password != null && newRecord.password!.isNotEmpty)
                  Text('Password: ${newRecord.password}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon)),
                Text('Associate Code: ${newRecord.associateId}'),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogCtx);
                context.go('/admin/customers');
              },
              child: const Text('View Customer List', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon)),
            ),
          ],
        ),
      );
    } else {
      _showSnackBar(message, isError: true);
    }
  }

  void _resetForm({bool showConfirmation = true}) {
    if (showConfirmation) {
      showDialog(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Reset Registration Form?'),
          content: const Text('All filled customer details will be cleared.'),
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
    _mobileCtrl.clear();
    _emailCtrl.clear();
    _panCtrl.clear();
    _relationNameCtrl.clear();
    _addressCtrl.clear();
    setState(() {
      _isAssociateVerified = false;
      _verifiedCode = '';
      _associateError = null;
      _associateCodeCtrl.clear();
      _associateNameCtrl.clear();
      _selectedRelation = 'Father';
    });
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? const Color(0xFFB4232C) : AppColors.maroon,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ═══════════════════════ PREMIUM FORM PIECES ═══════════════════════
  Timer? _verifyDebounce;
  String _verifiedCode = '';
  String? _associateError;

  InputDecoration _crDec(String label, IconData icon,
      {String? hint, Widget? suffix, String? prefixText, bool floatAlways = false}) {
    OutlineInputBorder b(Color c, double w) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: w));
    return InputDecoration(
      labelText: label,
      hintText: hint,
      floatingLabelBehavior: floatAlways ? FloatingLabelBehavior.always : FloatingLabelBehavior.auto,
      prefixText: prefixText,
      labelStyle: const TextStyle(color: _crSlate, fontSize: 13.5, fontWeight: FontWeight.w600),
      floatingLabelStyle: const TextStyle(color: _crMaroon, fontWeight: FontWeight.w800),
      hintStyle: const TextStyle(color: Color(0xFFB8ABA5), fontSize: 13),
      prefixIcon: Icon(icon, color: _crMaroon, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFFAF6F0),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      enabledBorder: b(_crGold.withValues(alpha: 0.30), 1),
      focusedBorder: b(_crMaroon, 1.5),
      errorBorder: b(const Color(0xFFB4232C), 1),
      focusedErrorBorder: b(const Color(0xFFB4232C), 1.5),
      border: b(_crGold.withValues(alpha: 0.30), 1),
    );
  }

  Widget _crSection({required String step, required IconData icon, required String title, required String subtitle, required Widget child}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _crGold.withValues(alpha: 0.28)),
        boxShadow: [BoxShadow(color: _crMaroon.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 7))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_crMaroon, _crDeep]),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _crGoldLight, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: _crInk)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(fontSize: 11.5, color: _crSlate)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: _crGold.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
            child: Text('STEP $step', style: const TextStyle(color: _crMaroon, fontSize: 9.5, fontWeight: FontWeight.w900, letterSpacing: 0.6)),
          ),
        ]),
        const SizedBox(height: 14),
        Container(height: 1, color: const Color(0xFFECE3D8)),
        const SizedBox(height: 16),
        child,
      ]),
    );
  }

  void _onAssociateCodeChanged(String value) {
    _verifyDebounce?.cancel();
    final code = value.trim().toUpperCase();
    setState(() {
      _isAssociateVerified = false;
      _associateNameCtrl.clear();
      _associateError = null;
    });
    if (code.length < 4) return;
    _verifyDebounce = Timer(const Duration(milliseconds: 650), () => _verifyAssociate(silent: true));
  }

  Widget _crHero() {
    Widget step(String n, String label, bool done) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: done ? const LinearGradient(colors: [_crGoldLight, _crGold]) : null,
                  border: done ? null : Border.all(color: Colors.white.withValues(alpha: 0.5)),
                ),
                child: done
                    ? const Icon(Icons.check_rounded, size: 12, color: _crDeep)
                    : Text(n, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        );
    final customerDone = _firstNameCtrl.text.trim().isNotEmpty &&
        _mobileCtrl.text.replaceAll(RegExp(r'\D'), '').length == 10 &&
        _addressCtrl.text.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_crMaroon, _crDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: _crMaroon.withValues(alpha: 0.28), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          right: -60,
          top: -70,
          child: Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _crGold.withValues(alpha: 0.16), width: 1.2)),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_crGoldLight, _crGold]),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.person_add_alt_1_rounded, color: _crDeep, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Customer Registration',
                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 3),
                Text('Register a new customer under a referral associate',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11.5, fontWeight: FontWeight.w500, height: 1.3)),
              ]),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            step('1', 'Associate', _isAssociateVerified),
            const SizedBox(width: 8),
            step('2', 'Customer', customerDone),
            const SizedBox(width: 8),
            step('3', 'Submit', false),
          ]),
        ]),
      ]),
    );
  }

  Widget _crVerifyButton() {
    final verified = _isAssociateVerified;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _isVerifyingAssociate ? null : () => _verifyAssociate(),
        child: Ink(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: verified ? const Color(0xFF2F7D52).withValues(alpha: 0.10) : _crMaroon,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: verified ? const Color(0xFF2F7D52).withValues(alpha: 0.35) : _crMaroon),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (_isVerifyingAssociate)
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: verified ? const Color(0xFF2F7D52) : Colors.white),
              )
            else
              Icon(verified ? Icons.verified_rounded : Icons.search_rounded,
                  size: 18, color: verified ? const Color(0xFF2F7D52) : Colors.white),
            const SizedBox(width: 6),
            Text(verified ? 'Verified' : 'Verify',
                style: TextStyle(
                    color: verified ? const Color(0xFF2F7D52) : Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
          ]),
        ),
      ),
    );
  }

  Widget _crAssociateStatus() {
    if (_isVerifyingAssociate) {
      return const Row(children: [
        SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.6, color: _crMaroon)),
        SizedBox(width: 8),
        Text('Checking associate code...', style: TextStyle(fontSize: 11.5, color: _crSlate, fontWeight: FontWeight.w600)),
      ]);
    }
    if (_isAssociateVerified) {
      return Row(children: [
        const Icon(Icons.check_circle_rounded, size: 15, color: Color(0xFF2F7D52)),
        const SizedBox(width: 6),
        Expanded(
          child: Text('Associate found: ${_associateNameCtrl.text} ($_verifiedCode)',
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF2F7D52), fontWeight: FontWeight.w700)),
        ),
      ]);
    }
    if (_associateError != null) {
      return Row(children: [
        const Icon(Icons.error_outline_rounded, size: 15, color: Color(0xFFB4232C)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(_associateError!,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFFB4232C), fontWeight: FontWeight.w700)),
        ),
      ]);
    }
    return const Row(children: [
      Icon(Icons.info_outline_rounded, size: 15, color: _crSlate),
      SizedBox(width: 6),
      Expanded(
        child: Text('Type the associate code – name will fill automatically',
            style: TextStyle(fontSize: 11.5, color: _crSlate, fontWeight: FontWeight.w600)),
      ),
    ]);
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
                'Customer Registration',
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
              _crHero(),
              const SizedBox(height: 16),

              // 1. Referral Associate
              _crSection(
                step: '1',
                icon: Icons.badge_outlined,
                title: 'Referral Associate',
                subtitle: 'Enter the code of the associate who referred',
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: TextFormField(
                        controller: _associateCodeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]')),
                          TextInputFormatter.withFunction(
                            (o, n) => n.copyWith(text: n.text.toUpperCase()),
                          ),
                        ],
                        style: const TextStyle(fontWeight: FontWeight.w800, color: _crInk, letterSpacing: 0.5),
                        decoration: _crDec('Associate Code *', Icons.person_pin_outlined, hint: 'e.g. DIR-123456'),
                        onChanged: _onAssociateCodeChanged,
                        onFieldSubmitted: (_) => _verifyAssociate(),
                        validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _crVerifyButton(),
                  ]),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _associateNameCtrl,
                    readOnly: true,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: _crInk),
                    decoration: _crDec(
                      'Associate Name (auto-filled)',
                      _isAssociateVerified ? Icons.verified_user_rounded : Icons.person_search_rounded,
                      hint: 'Will appear after the code is found',
                      floatAlways: true,
                      suffix: _isAssociateVerified
                          ? const Icon(Icons.check_circle_rounded, color: Color(0xFF2F7D52), size: 20)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _crAssociateStatus(),
                ]),
              ),
              const SizedBox(height: 16),

              // 2. Customer Information
              _crSection(
                step: '2',
                icon: Icons.person_outline_rounded,
                title: 'Customer Information',
                subtitle: 'Fields marked * are required',
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: TextFormField(
                        controller: _firstNameCtrl,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => setState(() {}),
                        decoration: _crDec('First Name *', Icons.person_rounded),
                        validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _lastNameCtrl,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: _crDec('Last Name', Icons.person_outline_rounded),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _mobileCtrl,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                    onChanged: (_) => setState(() {}),
                    decoration: _crDec(
                      'Mobile Number *',
                      Icons.phone_rounded,
                      prefixText: '+91  ',
                      hint: '9876543210',
                      suffix: _mobileCtrl.text.length == 10
                          ? const Icon(Icons.check_circle_rounded, color: Color(0xFF2F7D52), size: 20)
                          : null,
                    ),
                    validator: (val) {
                      final v = (val ?? '').replaceAll(RegExp(r'\D'), '');
                      if (v.isEmpty) return 'Required';
                      if (v.length != 10) return 'Enter a valid 10-digit mobile number';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: _crDec('Email Address', Icons.email_outlined, hint: 'customer@example.com'),
                    validator: (val) {
                      final v = (val ?? '').trim();
                      if (v.isNotEmpty && !RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,}$').hasMatch(v)) {
                        return 'Enter a valid email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: TextFormField(
                        controller: _panCtrl,
                        textCapitalization: TextCapitalization.characters,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                          LengthLimitingTextInputFormatter(10),
                          TextInputFormatter.withFunction((o, n) => n.copyWith(text: n.text.toUpperCase())),
                        ],
                        decoration: _crDec('PAN Number', Icons.credit_card_rounded, hint: 'ABCDE1234F'),
                        validator: (val) {
                          final v = (val ?? '').trim().toUpperCase();
                          if (v.isNotEmpty && !RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(v)) return 'Invalid PAN';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedRelation,
                        isExpanded: true,
                        borderRadius: BorderRadius.circular(14),
                        decoration: _crDec('Relation', Icons.family_restroom_rounded),
                        items: _relations.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedRelation = val);
                        },
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _relationNameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: _crDec('$_selectedRelation\'s Name', Icons.people_outline_rounded, hint: 'Enter $_selectedRelation\'s name'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _addressCtrl,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}),
                    decoration: _crDec('Full Address *', Icons.location_on_rounded, hint: 'Sector 4, Main Highway, City'),
                    validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                  ),
                ]),
              ),
              const SizedBox(height: 18),

              // Actions
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isSaving ? null : () => _resetForm(showConfirmation: true),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _crMaroon,
                      minimumSize: const Size.fromHeight(54),
                      side: BorderSide(color: _crMaroon.withValues(alpha: 0.35)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: const Icon(Icons.restart_alt_rounded, size: 19),
                    label: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _isSaving ? null : _submitCustomerRegistration,
                      child: Ink(
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _isSaving ? [_crMaroon.withValues(alpha: 0.6), _crDeep.withValues(alpha: 0.6)] : const [_crMaroon, _crDeep],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: _crMaroon.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 5))],
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          if (_isSaving)
                            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: _crGoldLight, strokeWidth: 2))
                          else
                            const Icon(Icons.how_to_reg_rounded, color: _crGoldLight, size: 20),
                          const SizedBox(width: 8),
                          Text(_isSaving ? 'Registering...' : 'Register Customer',
                              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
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

const _crMaroon = Color(0xFF6B0F1A);
const _crDeep = Color(0xFF3A0A10);
const _crGold = Color(0xFFC9A24A);
const _crGoldLight = Color(0xFFF3E3B5);
const _crInk = Color(0xFF2B1D1F);
const _crSlate = Color(0xFF7D6E6A);
