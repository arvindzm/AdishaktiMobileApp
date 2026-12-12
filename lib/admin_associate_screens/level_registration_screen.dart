import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../admin_associate_services/associate_service.dart';
import '../core/constants/app_assets.dart';
import '../core/theme/app_theme.dart';
import '../features/admin/common/widgets/admin_drawer.dart';

class LevelRegistrationScreen extends StatefulWidget {
  const LevelRegistrationScreen({super.key});

  @override
  State<LevelRegistrationScreen> createState() => _LevelRegistrationScreenState();
}

class _LevelRegistrationScreenState extends State<LevelRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final int _currentNavIndex = 2;

  final _sponsorIdCtrl = TextEditingController(text: 'ROOT');
  final _sponsorNameCtrl = TextEditingController();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _aadhaarCtrl = TextEditingController();

  String? _selectedDesignation = 'Root (25%)';
  List<String> _designations = [];
  bool _isLoadingDesignations = true;
  String? _designationError;
  bool _isVerifyingSponsor = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadDesignations();
    _verifySponsor();
  }

  @override
  void dispose() {
    _sponsorIdCtrl.dispose();
    _sponsorNameCtrl.dispose();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _mobileCtrl.dispose();
    _addressCtrl.dispose();
    _aadhaarCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDesignations() async {
    setState(() {
      _isLoadingDesignations = true;
      _designationError = null;
    });
    try {
      final list = await AssociateService.fetchDesignations();
      if (!mounted) return;
      setState(() {
        _isLoadingDesignations = false;
        _designations = List.from(list);
        if (_designations.isNotEmpty && (_selectedDesignation == null || !_designations.contains(_selectedDesignation))) {
          _selectedDesignation = _designations.first;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingDesignations = false;
        _designations = List.from(AssociateService.defaultDesignationMaster);
        if (_designations.isNotEmpty && (_selectedDesignation == null || !_designations.contains(_selectedDesignation))) {
          _selectedDesignation = _designations.first;
        }
      });
    }
  }

  Future<void> _verifySponsor() async {
    final code = _sponsorIdCtrl.text.trim();
    if (code.isEmpty) return;

    if (_isVerifyingSponsor) return;
    setState(() => _isVerifyingSponsor = true);

    try {
      final detail = await AssociateService.fetchSponsorDetails(code);
      if (!mounted) return;
      setState(() {
        _isVerifyingSponsor = false;
        if (detail != null && detail.sponsorName.isNotEmpty) {
          _sponsorNameCtrl.text = detail.sponsorName;
        } else {
          _sponsorNameCtrl.clear();
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isVerifyingSponsor = false;
        _sponsorNameCtrl.clear();
      });
    }
  }

  Future<void> _submitRegistration() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    final fName = _firstNameCtrl.text.trim();
    final mobile = _mobileCtrl.text.trim().replaceAll(RegExp(r'\D'), '');

    if (mobile.length != 10) {
      _showSnackBar('Please enter a valid 10-digit mobile number.', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final result = await AssociateService.registerLevelAssociateFields(
        sponsorCode: _sponsorIdCtrl.text.trim(),
        sponsorName: _sponsorNameCtrl.text.trim().isNotEmpty ? _sponsorNameCtrl.text.trim() : 'Adi Shakti Head Office',
        designation: _selectedDesignation!,
        firstName: fName,
        lastName: _lastNameCtrl.text.trim(),
        mobileNo: mobile,
        address: _addressCtrl.text.trim(),
        aadharNo: _aadhaarCtrl.text.trim(),
      );

      if (!mounted) return;

      if (result['success'] == true) {
        final assignedId = result['loginId']?.toString() ?? '';
        final tempPass = result['temporaryPassword']?.toString() ?? result['tempPassword']?.toString() ?? '';

        _showRegistrationSuccessDialog(
          name: '$fName ${_lastNameCtrl.text.trim()}'.trim(),
          loginId: assignedId,
          temporaryPassword: tempPass,
          sponsorCode: 'ROOT',
          designation: _selectedDesignation!,
        );

        _firstNameCtrl.clear();
        _lastNameCtrl.clear();
        _mobileCtrl.clear();
        _addressCtrl.clear();
        _aadhaarCtrl.clear();
      } else {
        final errorMsg = result['message']?.toString() ?? 'Failed to register level associate.';
        _showSnackBar(errorMsg, isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Registration Error: ${e.toString()}', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showRegistrationSuccessDialog({
    required String name,
    required String loginId,
    required String temporaryPassword,
    required String sponsorCode,
    required String designation,
  }) {
    bool obscurePassword = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dlgCtx) {
        return StatefulBuilder(
          builder: (context, setDlgState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: Color(0xFF2F7D52), size: 28),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text('Registration Successful', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF6F0),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFCFE6D7)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline, color: Color(0xFF2F7D52), size: 20),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Save credentials securely and instruct associate to change password upon first login.',
                              style: TextStyle(fontSize: 11.5, color: Color(0xFF2F7D52), fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text('Associate Name: $name', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 6),
                    Text('Sponsor Code: $sponsorCode (Adi Shakti)', style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                    const SizedBox(height: 4),
                    Text('Designation: $designation', style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                    const SizedBox(height: 14),

                    // Login ID Box with Copy Button
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF6F0),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFECE3D8)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('LOGIN ID', style: TextStyle(fontSize: 10, color: AppColors.muted, fontWeight: FontWeight.bold)),
                              Text(loginId.isNotEmpty ? loginId : 'AS-10205', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.maroon),
                            tooltip: 'Copy Login ID',
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: loginId));
                              _showSnackBar('Login ID copied to clipboard!');
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Temporary Password Box with Toggle Eye & Copy Button
                    if (temporaryPassword.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFBF3E4),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFF3E3B5)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('TEMPORARY PASSWORD', style: TextStyle(fontSize: 10, color: Color(0xFFB7832F), fontWeight: FontWeight.bold)),
                                Text(
                                  obscurePassword ? '••••••••••••' : temporaryPassword,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF8A6420)),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: Icon(obscurePassword ? Icons.visibility_off : Icons.visibility, size: 18, color: const Color(0xFFB7832F)),
                                  onPressed: () => setDlgState(() => obscurePassword = !obscurePassword),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.copy_rounded, size: 18, color: Color(0xFFB7832F)),
                                  tooltip: 'Copy Temporary Password',
                                  onPressed: () {
                                    Clipboard.setData(ClipboardData(text: temporaryPassword));
                                    _showSnackBar('Temporary Password copied to clipboard!');
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.maroon,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => Navigator.pop(dlgCtx),
                  child: const Text('Done', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildDesignationDropdown() {
    if (_isLoadingDesignations) {
      return Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF6F0),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _rgGold.withValues(alpha: 0.30)),
        ),
        child: const Row(
          children: [
            Icon(Icons.work_outline, color: _rgMaroon),
            SizedBox(width: 12),
            Text('Loading designations...', style: TextStyle(color: _rgSlate, fontSize: 13.5)),
            Spacer(),
            SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: _rgMaroon)),
          ],
        ),
      );
    }

    if (_designationError != null) {
      return InkWell(
        onTap: _loadDesignations,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFBEFEF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE29A9F)),
          ),
          child: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: Color(0xFFB4232C), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _designationError!,
                  style: const TextStyle(color: Color(0xFFB4232C), fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              const Icon(Icons.refresh_rounded, color: Color(0xFFB4232C), size: 20),
            ],
          ),
        ),
      );
    }

    final itemsList = _designations.isEmpty ? AssociateService.defaultDesignationMaster : _designations;
    final currentVal = (itemsList.contains(_selectedDesignation)) ? _selectedDesignation : itemsList.first;

    return DropdownButtonFormField<String>(
      initialValue: currentVal,
      isExpanded: true,
      menuMaxHeight: 350,
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _rgMaroon),
      style: const TextStyle(fontSize: 14, color: _rgInk, fontWeight: FontWeight.w600),
      decoration: _rgDec(
        'Select Designation *',
        Icons.workspace_premium_outlined,
        suffix: IconButton(
          icon: const Icon(Icons.refresh_rounded, size: 18, color: _rgSlate),
          tooltip: 'Refresh designations',
          onPressed: _loadDesignations,
        ),
      ),
      borderRadius: BorderRadius.circular(14),
      items: itemsList.map((d) {
        return DropdownMenuItem<String>(
          value: d,
          child: Text(
            d,
            style: const TextStyle(
              color: _rgInk,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }).toList(),
      onChanged: (val) {
        if (val != null) setState(() => _selectedDesignation = val);
      },
      validator: (val) {
        if (val == null || val.isEmpty) {
          return 'Designation is required';
        }
        return null;
      },
    );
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
  InputDecoration _rgDec(String label, IconData icon,
      {String? hint, Widget? suffix, String? prefixText, bool floatAlways = false}) {
    OutlineInputBorder b(Color c, double w) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: w));
    return InputDecoration(
      labelText: label,
      hintText: hint,
      floatingLabelBehavior: floatAlways ? FloatingLabelBehavior.always : FloatingLabelBehavior.auto,
      prefixText: prefixText,
      labelStyle: const TextStyle(color: _rgSlate, fontSize: 13.5, fontWeight: FontWeight.w600),
      floatingLabelStyle: const TextStyle(color: _rgMaroon, fontWeight: FontWeight.w800),
      hintStyle: const TextStyle(color: Color(0xFFB8ABA5), fontSize: 13),
      prefixIcon: Icon(icon, color: _rgMaroon, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFFAF6F0),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      enabledBorder: b(_rgGold.withValues(alpha: 0.30), 1),
      focusedBorder: b(_rgMaroon, 1.5),
      errorBorder: b(const Color(0xFFB4232C), 1),
      focusedErrorBorder: b(const Color(0xFFB4232C), 1.5),
      border: b(_rgGold.withValues(alpha: 0.30), 1),
    );
  }

  Widget _rgHero({required String title, required String subtitle, required IconData icon}) {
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
                  gradient: done ? const LinearGradient(colors: [_rgGoldLight, _rgGold]) : null,
                  border: done ? null : Border.all(color: Colors.white.withValues(alpha: 0.5)),
                ),
                child: done
                    ? const Icon(Icons.check_rounded, size: 12, color: _rgDeep)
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
    final sponsorDone = _sponsorNameCtrl.text.trim().isNotEmpty;
    final personalDone = _firstNameCtrl.text.trim().isNotEmpty &&
        _mobileCtrl.text.replaceAll(RegExp(r'\D'), '').length == 10 &&
        _addressCtrl.text.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_rgMaroon, _rgDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: _rgMaroon.withValues(alpha: 0.28), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          right: -60,
          top: -70,
          child: Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _rgGold.withValues(alpha: 0.16), width: 1.2)),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_rgGoldLight, _rgGold]),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: _rgDeep, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 3),
                Text(subtitle,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11.5, fontWeight: FontWeight.w500, height: 1.3)),
              ]),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            step('1', 'Sponsor', sponsorDone),
            const SizedBox(width: 8),
            step('2', 'Personal', personalDone),
            const SizedBox(width: 8),
            step('3', 'Submit', false),
          ]),
        ]),
      ]),
    );
  }

  Widget _rgSection({required String step, required IconData icon, required String title, required String subtitle, required Widget child}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _rgGold.withValues(alpha: 0.28)),
        boxShadow: [BoxShadow(color: _rgMaroon.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 7))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_rgMaroon, _rgDeep]),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _rgGoldLight, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: _rgInk)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(fontSize: 11.5, color: _rgSlate)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: _rgGold.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
            child: Text('STEP $step', style: const TextStyle(color: _rgMaroon, fontSize: 9.5, fontWeight: FontWeight.w900, letterSpacing: 0.6)),
          ),
        ]),
        const SizedBox(height: 14),
        Container(height: 1, color: const Color(0xFFECE3D8)),
        const SizedBox(height: 16),
        child,
      ]),
    );
  }

  Widget _rgSponsorBadge() {
    final verified = _sponsorNameCtrl.text.trim().isNotEmpty;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _isVerifyingSponsor ? null : _verifySponsor,
        child: Ink(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: verified ? const Color(0xFF2F7D52).withValues(alpha: 0.10) : _rgMaroon,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: verified ? const Color(0xFF2F7D52).withValues(alpha: 0.35) : _rgMaroon),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (_isVerifyingSponsor)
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
                'Level Registration',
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
              _rgHero(
                title: 'Level Associate Registration',
                subtitle: 'Register a new level associate under an active sponsor',
                icon: Icons.app_registration_rounded,
              ),
              const SizedBox(height: 16),

              // 1. Sponsor & Designation
              _rgSection(
                step: '1',
                icon: Icons.badge_outlined,
                title: 'Sponsor & Designation',
                subtitle: 'Sponsor is verified automatically',
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Expanded(
                      child: TextFormField(
                        controller: _sponsorIdCtrl,
                        readOnly: true,
                        style: const TextStyle(fontWeight: FontWeight.w800, color: _rgInk, letterSpacing: 0.5),
                        decoration: _rgDec('Sponsor Code', Icons.lock_outline_rounded, hint: 'ROOT', floatAlways: true),
                        validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _rgSponsorBadge(),
                  ]),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _sponsorNameCtrl,
                    readOnly: true,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: _rgInk),
                    decoration: _rgDec(
                      'Sponsor Name (auto-filled)',
                      Icons.account_tree_outlined,
                      floatAlways: true,
                      suffix: _sponsorNameCtrl.text.trim().isNotEmpty
                          ? const Icon(Icons.check_circle_rounded, color: Color(0xFF2F7D52), size: 20)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildDesignationDropdown(),
                ]),
              ),
              const SizedBox(height: 16),

              // 2. Personal Details
              _rgSection(
                step: '2',
                icon: Icons.person_outline_rounded,
                title: 'Personal Details',
                subtitle: 'Fields marked * are required',
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: TextFormField(
                        controller: _firstNameCtrl,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => setState(() {}),
                        decoration: _rgDec('First Name *', Icons.person_rounded),
                        validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _lastNameCtrl,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: _rgDec('Last Name', Icons.person_outline_rounded),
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
                    decoration: _rgDec(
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
                    controller: _addressCtrl,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}),
                    decoration: _rgDec('Full Address *', Icons.location_on_rounded, hint: 'e.g. Sector 4, Main Highway, City'),
                    validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _aadhaarCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(12)],
                    decoration: _rgDec('Aadhaar Number (Optional)', Icons.credit_card_rounded, hint: '12-digit Aadhaar number'),
                    validator: (val) {
                      final v = (val ?? '').trim();
                      if (v.isNotEmpty && v.length != 12) return 'Aadhaar must be 12 digits';
                      return null;
                    },
                  ),
                ]),
              ),
              const SizedBox(height: 18),

              // Info note
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _rgGold.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _rgGold.withValues(alpha: 0.30)),
                ),
                child: const Row(children: [
                  Icon(Icons.info_outline_rounded, size: 18, color: _rgMaroon),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('Login ID and a temporary password will be created automatically after registration.',
                        style: TextStyle(fontSize: 11.5, color: _rgInk, height: 1.35, fontWeight: FontWeight.w500)),
                  ),
                ]),
              ),
              const SizedBox(height: 16),

              // Submit
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _isSaving ? null : _submitRegistration,
                  child: Ink(
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _isSaving ? [_rgMaroon.withValues(alpha: 0.6), _rgDeep.withValues(alpha: 0.6)] : const [_rgMaroon, _rgDeep],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: _rgMaroon.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 5))],
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      if (_isSaving)
                        const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: _rgGoldLight, strokeWidth: 2))
                      else
                        const Icon(Icons.how_to_reg_rounded, color: _rgGoldLight, size: 20),
                      const SizedBox(width: 10),
                      Text(_isSaving ? 'Registering...' : 'Register Level Associate',
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                ),
              ),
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

const _rgMaroon = Color(0xFF6B0F1A);
const _rgDeep = Color(0xFF3A0A10);
const _rgGold = Color(0xFFC9A24A);
const _rgGoldLight = Color(0xFFF3E3B5);
const _rgInk = Color(0xFF2B1D1F);
const _rgSlate = Color(0xFF7D6E6A);
