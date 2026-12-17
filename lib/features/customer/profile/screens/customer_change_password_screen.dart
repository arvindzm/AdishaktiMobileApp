import 'package:material_ui/material_ui.dart';
import '../services/customer_password_service.dart';
import '../widgets/customer_profile_form_field.dart';

class CustomerChangePasswordScreen extends StatefulWidget {
  const CustomerChangePasswordScreen({super.key});

  @override
  State<CustomerChangePasswordScreen> createState() => _CustomerChangePasswordScreenState();
}

class _CustomerChangePasswordScreenState extends State<CustomerChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  bool _isSubmitting = false;

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submitChangePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final oldPwd = _oldPasswordController.text.trim();
    final newPwd = _newPasswordController.text.trim();
    final confirmPwd = _confirmPasswordController.text.trim();

    final result = await CustomerPasswordService.changePassword(
      oldPassword: oldPwd,
      newPassword: newPwd,
      confirmPassword: confirmPwd,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    final isSuccess = result['success'] == true;
    final message = result['message']?.toString() ?? 'Password update processed.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? const Color(0xFF2F7D52) : const Color(0xFFB4232C),
      ),
    );

    if (isSuccess) {
      _oldPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      setState(() {});
    }
  }

  // ───────── password strength (sirf hint, validation same hai) ─────────
  String get _newPwd => _newPasswordController.text.trim();

  List<(String, bool)> get _rules => [
        ('Kam se kam 6 characters', _newPwd.length >= 6),
        ('Ek number (0-9)', RegExp(r'[0-9]').hasMatch(_newPwd)),
        ('Ek capital letter (A-Z)', RegExp(r'[A-Z]').hasMatch(_newPwd)),
        ('Ek special character (@ # \$ ...)', RegExp(r'[^A-Za-z0-9]').hasMatch(_newPwd)),
        ('Purane password se alag', _newPwd.isNotEmpty && _newPwd != _oldPasswordController.text.trim()),
        ('Confirm password match', _newPwd.isNotEmpty && _newPwd == _confirmPasswordController.text.trim()),
      ];

  int get _score {
    if (_newPwd.isEmpty) return 0;
    var s = 0;
    if (_newPwd.length >= 6) s++;
    if (_newPwd.length >= 10) s++;
    if (RegExp(r'[0-9]').hasMatch(_newPwd)) s++;
    if (RegExp(r'[A-Z]').hasMatch(_newPwd) && RegExp(r'[a-z]').hasMatch(_newPwd)) s++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(_newPwd)) s++;
    return s;
  }

  (String, Color) get _strength {
    final s = _score;
    if (_newPwd.isEmpty) return ('Type new password', CustUi.slate);
    if (s <= 1) return ('Weak', CustUi.red);
    if (s <= 3) return ('Medium', CustUi.amber);
    return ('Strong', CustUi.green);
  }

  void _touch(String _) => setState(() {});

  Widget _eye(bool obscure, VoidCallback f) => IconButton(
        icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 19, color: CustUi.slate),
        onPressed: f,
      );

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _hero(),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, cons) {
            final wide = cons.maxWidth > 820;
            final form = _formSection();
            final side = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _rulesSection(),
              const SizedBox(height: 14),
              _tipsCard(),
            ]);
            if (!wide) {
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [form, const SizedBox(height: 14), side]);
            }
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 6, child: form),
              const SizedBox(width: 14),
              Expanded(flex: 5, child: side),
            ]);
          }),
          const SizedBox(height: 90),
        ],
      ),
    );
  }

  Widget _hero() => CustUi.hero(
        tag: 'MY PROFILE • SECURITY',
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Change Password', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text.rich(
                TextSpan(style: TextStyle(color: CustUi.goldLight.withValues(alpha: 0.9), fontSize: 12, height: 1.4), children: const [
                  TextSpan(text: 'Apna account safe rakhne ke liye '),
                  TextSpan(text: 'strong password', style: TextStyle(color: Color(0xFFF3C553), fontWeight: FontWeight.w800)),
                  TextSpan(text: ' rakhein aur kisi ke saath share na karein.'),
                ]),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                CustUi.heroChip(Icons.lock_clock_rounded, 'Min 6 characters'),
                CustUi.heroChip(Icons.shield_moon_rounded, 'Encrypted & secure'),
              ]),
            ]),
          ),
          const SizedBox(width: 10),
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(colors: [CustUi.gold.withValues(alpha: 0.35), CustUi.gold.withValues(alpha: 0.08)]),
              border: Border.all(color: CustUi.gold.withValues(alpha: 0.7)),
            ),
            child: const Icon(Icons.shield_rounded, color: Color(0xFFF3D58A), size: 32),
          ),
        ]),
      );

  Widget _formSection() {
    final st = _strength;
    return CustUi.section(
      icon: Icons.password_rounded,
      title: 'Update Password',
      subtitle: 'Purana password daalein, phir naya set karein',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CustomerProfileFormField(
          label: 'Current Password',
          hint: 'Enter current password',
          controller: _oldPasswordController,
          prefixIcon: Icons.lock_outline_rounded,
          obscureText: _obscureOld,
          onChanged: _touch,
          suffixIcon: _eye(_obscureOld, () => setState(() => _obscureOld = !_obscureOld)),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Enter current old password';
            return null;
          },
        ),
        const SizedBox(height: 14),
        CustomerProfileFormField(
          label: 'New Password',
          hint: 'Enter new password',
          controller: _newPasswordController,
          prefixIcon: Icons.lock_reset_outlined,
          obscureText: _obscureNew,
          onChanged: _touch,
          suffixIcon: _eye(_obscureNew, () => setState(() => _obscureNew = !_obscureNew)),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Enter new password';
            if (v.trim().length < 6) return 'Password must be at least 6 characters long';
            if (v.trim() == _oldPasswordController.text.trim()) return 'New password must be different from current password';
            return null;
          },
        ),
        const SizedBox(height: 10),
        // Strength meter
        Row(children: [
          for (var i = 0; i < 4; i++)
            Expanded(
              child: Container(
                height: 6,
                margin: EdgeInsets.only(right: i == 3 ? 0 : 5),
                decoration: BoxDecoration(
                  color: i < (_score == 0 ? 0 : (_score <= 1 ? 1 : (_score <= 3 ? 2 : 4))) ? st.$2 : const Color(0xFFEFE6DB),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          Icon(Icons.speed_rounded, size: 14, color: st.$2),
          const SizedBox(width: 5),
          Text('Strength: ${st.$1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: st.$2)),
        ]),
        const SizedBox(height: 14),
        CustomerProfileFormField(
          label: 'Confirm New Password',
          hint: 'Re-enter new password',
          controller: _confirmPasswordController,
          prefixIcon: Icons.check_circle_outline_rounded,
          obscureText: _obscureConfirm,
          onChanged: _touch,
          suffixIcon: _eye(_obscureConfirm, () => setState(() => _obscureConfirm = !_obscureConfirm)),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Confirm new password';
            if (v.trim() != _newPasswordController.text.trim()) return 'Passwords do not match';
            return null;
          },
        ),
        const SizedBox(height: 18),
        CustUi.primaryButton(
          label: _isSubmitting ? 'Updating Password...' : 'Update Password',
          icon: Icons.verified_user_rounded,
          busy: _isSubmitting,
          onTap: _submitChangePassword,
        ),
      ]),
    );
  }

  Widget _rulesSection() {
    final rules = _rules;
    final done = rules.where((r) => r.$2).length;
    return CustUi.section(
      icon: Icons.checklist_rounded,
      title: 'Password Checklist',
      subtitle: '$done / ${rules.length} complete',
      child: Column(children: [
        for (final r in rules)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: r.$2 ? CustUi.green : const Color(0xFFF4ECE2),
                  shape: BoxShape.circle,
                ),
                child: Icon(r.$2 ? Icons.check_rounded : Icons.remove_rounded, size: 14, color: r.$2 ? Colors.white : CustUi.slate),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(r.$1,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: r.$2 ? CustUi.ink : CustUi.slate)),
              ),
            ]),
          ),
      ]),
    );
  }

  Widget _tipsCard() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E6),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFF0D48E), width: 1.5),
        ),
        child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.tips_and_updates_rounded, size: 20, color: Color(0xFF9A5B0D)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Tip: Apna naam, mobile number ya date of birth password me na rakhein. '
              'Password change hone ke baad agli baar naye password se login karein.',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF9A5B0D), fontWeight: FontWeight.w600, height: 1.4),
            ),
          ),
        ]),
      );
}
