import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../services/associate_password_service.dart';
import '../widgets/profile_form_field.dart';

class AssociateChangePasswordScreen extends StatefulWidget {
  const AssociateChangePasswordScreen({super.key});

  @override
  State<AssociateChangePasswordScreen> createState() => _AssociateChangePasswordScreenState();
}

class _AssociateChangePasswordScreenState extends State<AssociateChangePasswordScreen> {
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

  Future<void> _submitChangePassword() async {
    if (!_formKey.currentState!.validate()) return;

    final oldPass = _oldPasswordController.text;
    final newPass = _newPasswordController.text;
    final confirmPass = _confirmPasswordController.text;

    if (newPass != confirmPass) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('New password and confirm password do not match.'),
          backgroundColor: Color(0xFFB4232C),
        ),
      );
      return;
    }

    if (oldPass == newPass) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('New password cannot be identical to your current password.'),
          backgroundColor: Color(0xFFB4232C),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final result = await AssociatePasswordService.changePassword(
      oldPassword: oldPass,
      newPassword: newPass,
      confirmPassword: confirmPass,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    final isSuccess = result['success'] == true;
    final message = result['message']?.toString() ?? 'Password update processed.';

    if (isSuccess) {
      _oldPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? const Color(0xFF2F7D52) : const Color(0xFFB4232C),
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
            // Password Policy Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.gold),
              ),
              child: const Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.all(Radius.circular(12))),
                    child: SizedBox(width: 40, height: 40, child: Icon(Icons.shield_outlined, color: AppColors.goldLight, size: 20)),
                  ),
                  SizedBox(width: 4),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Security Guidelines',
                          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon, fontSize: 13),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Use at least 6 characters. Never share your password with anyone.',
                          style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Password Input Fields Card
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
                          decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.all(Radius.circular(10))),
                          child: SizedBox(width: 34, height: 34, child: Icon(Icons.lock_reset_outlined, color: AppColors.goldLight, size: 17)),
                        ),
                        SizedBox(width: 4),
                        SizedBox(width: 8),
                        Text(
                          'Change Account Password',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 16),

                    // Old Password Field
                    ProfileFormField(
                      label: 'Current Old Password',
                      hint: 'Enter current password',
                      controller: _oldPasswordController,
                      obscureText: _obscureOld,
                      prefixIcon: Icons.lock_outline_rounded,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureOld ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: AppColors.muted,
                          size: 20,
                        ),
                        onPressed: () => setState(() => _obscureOld = !_obscureOld),
                      ),
                      validator: (v) => (v == null || v.isEmpty) ? 'Please enter your current password' : null,
                    ),
                    const SizedBox(height: 16),

                    // New Password Field
                    ProfileFormField(
                      label: 'New Password',
                      hint: 'Enter new password (min. 6 chars)',
                      controller: _newPasswordController,
                      obscureText: _obscureNew,
                      prefixIcon: Icons.lock_reset_outlined,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureNew ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: AppColors.muted,
                          size: 20,
                        ),
                        onPressed: () => setState(() => _obscureNew = !_obscureNew),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Please enter new password';
                        if (v.length < 6) return 'Password must be at least 6 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Confirm Password Field
                    ProfileFormField(
                      label: 'Confirm New Password',
                      hint: 'Re-enter new password',
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirm,
                      prefixIcon: Icons.check_circle_outline,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: AppColors.muted,
                          size: 20,
                        ),
                        onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Please confirm new password';
                        if (v != _newPasswordController.text) return 'Passwords do not match';
                        return null;
                      },
                    ),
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
              onPressed: _isSubmitting ? null : _submitChangePassword,
              icon: _isSubmitting
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.key_rounded),
              label: Text(
                _isSubmitting ? 'Updating Password...' : 'Update Account Password',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
