import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_assets.dart';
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
    _accountNumberController.dispose();
    _bankNameController.dispose();
    _bankBranchController.dispose();
    _ifscController.dispose();
    _addressController.dispose();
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
            // Avatar Profile Header Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.cream,
                            border: Border.all(color: AppColors.gold, width: 2),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              AppAssets.logo,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => const Icon(
                                Icons.person,
                                size: 48,
                                color: AppColors.maroon,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: AppColors.maroon,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt_outlined, color: Colors.white, size: 14),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _profile.fullName.isNotEmpty ? _profile.fullName : 'Customer Partner',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Account ID: ${_profile.customerId}',
                            style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2F7D52).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Verified Active Account',
                              style: TextStyle(color: Color(0xFF2F7D52), fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Personal Information Card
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
                        Icon(Icons.person_outline_rounded, color: AppColors.maroon, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Personal Information',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.maroon),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: CustomerProfileFormField(
                            label: 'First Name',
                            controller: _firstNameController,
                            prefixIcon: Icons.person_outline,
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter first name' : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: CustomerProfileFormField(
                            label: 'Last Name',
                            controller: _lastNameController,
                            prefixIcon: Icons.person_outline,
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter last name' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    CustomerProfileFormField(
                      label: 'Mobile Number',
                      controller: _mobileController,
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter mobile number' : null,
                    ),
                    const SizedBox(height: 14),

                    CustomerProfileFormField(
                      label: 'Email Address',
                      controller: _emailController,
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter email address' : null,
                    ),
                    const SizedBox(height: 14),

                    CustomerProfileFormField(
                      label: 'Residential Address',
                      controller: _addressController,
                      prefixIcon: Icons.home_outlined,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Banking & Financial Details Card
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
                        Icon(Icons.account_balance_outlined, color: AppColors.maroon, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Banking & Settlement Information',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.maroon),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 16),

                    CustomerProfileFormField(
                      label: 'Account Number',
                      controller: _accountNumberController,
                      prefixIcon: Icons.credit_card_outlined,
                    ),
                    const SizedBox(height: 14),

                    CustomerProfileFormField(
                      label: 'Bank Name',
                      controller: _bankNameController,
                      prefixIcon: Icons.account_balance_outlined,
                    ),
                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          child: CustomerProfileFormField(
                            label: 'Bank Branch',
                            controller: _bankBranchController,
                            prefixIcon: Icons.location_on_outlined,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: CustomerProfileFormField(
                            label: 'IFSC Code',
                            controller: _ifscController,
                            prefixIcon: Icons.tag_outlined,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Save Button
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.maroon,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _isSaving ? null : _saveProfile,
              icon: _isSaving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.save_outlined),
              label: Text(
                _isSaving ? 'Saving Profile Changes...' : 'Save Profile Changes',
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
