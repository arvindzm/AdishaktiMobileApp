import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../employee/live_camera_dialog.dart';
import '../models/associate_profile_model.dart';
import '../services/associate_profile_service.dart';
import '../widgets/profile_form_field.dart';

class AssociateUpdateProfileScreen extends StatefulWidget {
  const AssociateUpdateProfileScreen({super.key});

  @override
  State<AssociateUpdateProfileScreen> createState() => _AssociateUpdateProfileScreenState();
}

class _AssociateUpdateProfileScreenState extends State<AssociateUpdateProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _accountNoController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _bankBranchController = TextEditingController();
  final _ifscController = TextEditingController();

  File? _newProfileImage;
  String _profilePicUrl = '';
  String _loginId = '';
  String _associateLevel = 'Associate';

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _accountNoController.dispose();
    _bankNameController.dispose();
    _bankBranchController.dispose();
    _ifscController.dispose();
    super.dispose();
  }

  Future<void> _loadProfileData() async {
    setState(() => _isLoading = true);
    try {
      final userId = await SessionStorage.getUserId() ?? '';
      _loginId = userId;

      final profile = await AssociateProfileService.fetchProfile();

      if (!mounted) return;
      setState(() {
        _firstNameController.text = profile.firstName;
        _lastNameController.text = profile.lastName;
        _mobileController.text = profile.mobile;
        _emailController.text = profile.email;
        _accountNoController.text = profile.accountNumber;
        _bankNameController.text = profile.bankName;
        _bankBranchController.text = profile.bankBranch;
        _ifscController.text = profile.ifsc;
        _profilePicUrl = profile.profilePictureUrl;
        _associateLevel = profile.designation.isNotEmpty ? profile.designation : 'Associate';
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _pickProfilePicture() async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (modalContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Change Profile Picture',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: AppColors.maroon),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.pop(modalContext, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: AppColors.maroon),
                title: const Text('Take Live Photo with Camera'),
                onTap: () => Navigator.pop(modalContext, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );

    if (source != null) {
      try {
        if (!mounted) return;
        final XFile? picked = source == ImageSource.camera
            ? await takeLivePhotoXFile(context, front: true, title: 'Take Profile Photo', maxWidth: 1000, imageQuality: 85)
            : await picker.pickImage(
                source: source,
                maxWidth: 1000,
                maxHeight: 1000,
                imageQuality: 85,
              );
        if (picked != null) {
          setState(() {
            _newProfileImage = File(picked.path);
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to pick profile picture: ${e.toString()}')),
          );
        }
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final model = AssociateProfileModel(
      loginId: _loginId,
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      mobile: _mobileController.text.trim(),
      email: _emailController.text.trim(),
      accountNumber: _accountNoController.text.trim(),
      bankName: _bankNameController.text.trim(),
      bankBranch: _bankBranchController.text.trim(),
      ifsc: _ifscController.text.trim(),
      profilePictureUrl: _profilePicUrl,
    );

    final result = await AssociateProfileService.updateProfile(
      profile: model,
      avatarFile: _newProfileImage,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    final isSuccess = result['success'] == true;
    final message = result['message']?.toString() ?? (isSuccess ? 'Profile updated successfully!' : 'Update failed.');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? const Color(0xFF2F7D52) : const Color(0xFFB4232C),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(color: AppColors.maroon),
        ),
      );
    }

    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Profile Header Card with Avatar Selection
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
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.gold, width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.maroon.withValues(alpha: 0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 46,
                            backgroundColor: AppColors.deepMaroon,
                            backgroundImage: _newProfileImage != null
                                ? FileImage(_newProfileImage!) as ImageProvider
                                : (_profilePicUrl.isNotEmpty ? NetworkImage(_profilePicUrl) : null),
                            child: (_newProfileImage == null && _profilePicUrl.isEmpty)
                                ? Text(
                                    _firstNameController.text.isNotEmpty
                                        ? _firstNameController.text[0].toUpperCase()
                                        : 'A',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        GestureDetector(
                          onTap: _pickProfilePicture,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: AppColors.maroon,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${_firstNameController.text} ${_lastNameController.text}'.trim(),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.maroon,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Associate ID: ${_loginId.isNotEmpty ? _loginId : "-"} • $_associateLevel',
                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Personal Information Card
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
                          child: SizedBox(width: 34, height: 34, child: Icon(Icons.person_outline_rounded, color: AppColors.goldLight, size: 17)),
                        ),
                        SizedBox(width: 4),
                        SizedBox(width: 8),
                        Text(
                          'Personal Details',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.maroon,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'First Name',
                      hint: 'Enter first name',
                      controller: _firstNameController,
                      prefixIcon: Icons.badge_outlined,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'First name is required' : null,
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'Last Name',
                      hint: 'Enter last name',
                      controller: _lastNameController,
                      prefixIcon: Icons.badge_outlined,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Last name is required' : null,
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'Mobile Number',
                      hint: '10-digit mobile number',
                      controller: _mobileController,
                      keyboardType: TextInputType.phone,
                      prefixIcon: Icons.phone_android_outlined,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Mobile number is required';
                        final clean = v.replaceAll(RegExp(r'\D'), '');
                        if (clean.length < 10) return 'Enter a valid 10-digit mobile number';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'Email Address',
                      hint: 'example@domain.com',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: Icons.email_outlined,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Email address is required';
                        if (!v.contains('@') || !v.contains('.')) return 'Enter a valid email address';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Bank Account Information Card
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
                          child: SizedBox(width: 34, height: 34, child: Icon(Icons.account_balance_outlined, color: AppColors.goldLight, size: 17)),
                        ),
                        SizedBox(width: 4),
                        SizedBox(width: 8),
                        Text(
                          'Bank Account Details',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.maroon,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'Bank Name',
                      hint: 'e.g. State Bank of India',
                      controller: _bankNameController,
                      prefixIcon: Icons.account_balance_outlined,
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'Account Number',
                      hint: 'Enter account number',
                      controller: _accountNoController,
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.credit_card_outlined,
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'Bank Branch',
                      hint: 'e.g. Main Branch, City',
                      controller: _bankBranchController,
                      prefixIcon: Icons.location_city_outlined,
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'IFSC Code',
                      hint: 'e.g. SBIN0001234',
                      controller: _ifscController,
                      prefixIcon: Icons.code_outlined,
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
              onPressed: _isSaving ? null : _saveProfile,
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _isSaving ? 'Updating Profile...' : 'Save Profile Changes',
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
