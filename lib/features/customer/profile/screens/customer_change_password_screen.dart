import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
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
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Security Info Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
              ),
              child: const Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.shield_outlined, color: AppColors.maroon, size: 22),
                        SizedBox(width: 8),
                        Text(
                          'Account Security & Password',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon),
                        ),
                      ],
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Regularly update your customer account password to maintain maximum account security.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Form Card
            Card(
              elevation: 1.5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.lock_outline_rounded, color: AppColors.maroon, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Update Password Credentials',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.maroon),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 16),

                    // Old Password
                    CustomerProfileFormField(
                      label: 'Current Old Password',
                      controller: _oldPasswordController,
                      prefixIcon: Icons.lock_outline_rounded,
                      obscureText: _obscureOld,
                      suffixIcon: IconButton(
                        icon: Icon(_obscureOld ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18, color: AppColors.muted),
                        onPressed: () => setState(() => _obscureOld = !_obscureOld),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Enter current old password';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    // New Password
                    CustomerProfileFormField(
                      label: 'New Password',
                      controller: _newPasswordController,
                      prefixIcon: Icons.lock_reset_outlined,
                      obscureText: _obscureNew,
                      suffixIcon: IconButton(
                        icon: Icon(_obscureNew ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18, color: AppColors.muted),
                        onPressed: () => setState(() => _obscureNew = !_obscureNew),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Enter new password';
                        if (v.trim().length < 6) return 'Password must be at least 6 characters long';
                        if (v.trim() == _oldPasswordController.text.trim()) return 'New password must be different from current password';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    // Confirm Password
                    CustomerProfileFormField(
                      label: 'Confirm New Password',
                      controller: _confirmPasswordController,
                      prefixIcon: Icons.check_circle_outline_rounded,
                      obscureText: _obscureConfirm,
                      suffixIcon: IconButton(
                        icon: Icon(_obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18, color: AppColors.muted),
                        onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Confirm new password';
                        if (v.trim() != _newPasswordController.text.trim()) return 'Passwords do not match';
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
                  : const Icon(Icons.check_circle_outline_rounded),
              label: Text(
                _isSubmitting ? 'Updating Password...' : 'Update Password Credentials',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}
