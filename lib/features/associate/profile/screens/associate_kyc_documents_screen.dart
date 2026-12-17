import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/associate_kyc_model.dart';
import '../services/associate_kyc_service.dart';
import '../models/associate_profile_model.dart';
import '../services/associate_profile_service.dart';
import '../widgets/kyc_document_upload_card.dart';
import '../widgets/profile_form_field.dart';

class AssociateKycDocumentsScreen extends StatefulWidget {
  const AssociateKycDocumentsScreen({super.key});

  @override
  State<AssociateKycDocumentsScreen> createState() => _AssociateKycDocumentsScreenState();
}

class _AssociateKycDocumentsScreenState extends State<AssociateKycDocumentsScreen> {
  final _formKey = GlobalKey<FormState>();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _fatherNameController = TextEditingController();
  final _addressController = TextEditingController();

  final _accountNoController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _bankBranchController = TextEditingController();
  final _ifscController = TextEditingController();

  final _aadhaarNoController = TextEditingController();
  final _panNoController = TextEditingController();

  String _relation = 'Father';

  File? _aadhaarFrontFile;
  File? _aadhaarBackFile;
  File? _panImageFile;
  File? _profilePicFile;
  File? _signatureFile;

  AssociateKycModel _kycModel = const AssociateKycModel();

  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadKycData();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _fatherNameController.dispose();
    _addressController.dispose();
    _accountNoController.dispose();
    _bankNameController.dispose();
    _bankBranchController.dispose();
    _ifscController.dispose();
    _aadhaarNoController.dispose();
    _panNoController.dispose();
    super.dispose();
  }

  Future<void> _loadKycData() async {
    setState(() => _isLoading = true);
    try {
      final kyc = await AssociateKycService.fetchKycDetails();
      // KYC abhi submit nahi hua ho to profile (registration) ki details pehle se bhar do
      AssociateProfileModel? pr;
      try {
        pr = await AssociateProfileService.fetchProfile();
      } catch (_) {}
      String or(String a, String? b) => a.isNotEmpty ? a : (b ?? '');

      if (!mounted) return;
      setState(() {
        _kycModel = kyc;
        _firstNameController.text = or(kyc.firstName, pr?.firstName);
        _lastNameController.text = or(kyc.lastName, pr?.lastName);
        _mobileController.text = or(kyc.mobile, pr?.mobile);
        _emailController.text = or(kyc.email, pr?.email);
        _relation = kyc.relation.isNotEmpty ? kyc.relation : 'Father';
        _fatherNameController.text = kyc.fatherName;
        _addressController.text = or(kyc.address, pr?.address);

        _accountNoController.text = or(kyc.accountNumber, pr?.accountNumber);
        _bankNameController.text = or(kyc.bankName, pr?.bankName);
        _bankBranchController.text = or(kyc.bankBranch, pr?.bankBranch);
        _ifscController.text = or(kyc.ifsc, pr?.ifsc);

        _aadhaarNoController.text = kyc.aadhaarNo;
        _panNoController.text = kyc.panNo;

        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _submitKyc() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final updatedKyc = _kycModel.copyWith(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      mobile: _mobileController.text.trim(),
      email: _emailController.text.trim(),
      relation: _relation,
      fatherName: _fatherNameController.text.trim(),
      address: _addressController.text.trim(),
      accountNumber: _accountNoController.text.trim(),
      bankName: _bankNameController.text.trim(),
      bankBranch: _bankBranchController.text.trim(),
      ifsc: _ifscController.text.trim(),
      aadhaarNo: _aadhaarNoController.text.trim(),
      panNo: _panNoController.text.trim(),
      aadhaarStatus: (_aadhaarFrontFile != null || _aadhaarBackFile != null) ? 'Pending' : _kycModel.aadhaarStatus,
      panStatus: (_panImageFile != null) ? 'Pending' : _kycModel.panStatus,
      kycOverallStatus: 'Pending',
    );

    final result = await AssociateKycService.submitKycDocuments(
      kyc: updatedKyc,
      documentFiles: {
        'aadhar_front': _aadhaarFrontFile,
        'aadhar_back': _aadhaarBackFile,
        'pan_image': _panImageFile,
        'profile_pic': _profilePicFile,
        'signature': _signatureFile,
      },
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    final isSuccess = result['success'] == true;
    final message = result['message']?.toString() ?? 'KYC submission completed.';

    if (isSuccess) {
      setState(() {
        _kycModel = updatedKyc.copyWith(kycOverallStatus: 'Pending');
      });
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
            // KYC Warning Note Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF2F2),
                borderRadius: BorderRadius.circular(12),
                border: const Border(
                  left: BorderSide(color: AppColors.maroon, width: 4),
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: AppColors.maroon, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'KYC Verification Required',
                        style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon, fontSize: 13.5),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Note: Please update and upload valid KYC documents. Payout requests will only be processed after KYC verification.',
                    style: TextStyle(color: AppColors.maroon, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Section 1: Personal Details
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.person_pin_outlined, color: AppColors.maroon, size: 20),
                        SizedBox(width: 8),
                        Text(
                          '1. Personal Details',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.maroon),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'First Name',
                      controller: _firstNameController,
                      prefixIcon: Icons.badge_outlined,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'First name is required' : null,
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'Last Name',
                      controller: _lastNameController,
                      prefixIcon: Icons.badge_outlined,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Last name is required' : null,
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'Mobile Number',
                      controller: _mobileController,
                      keyboardType: TextInputType.phone,
                      prefixIcon: Icons.phone_android_outlined,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Mobile number is required' : null,
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'Email Address',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: Icons.email_outlined,
                    ),
                    const SizedBox(height: 14),

                    // Relation Dropdown
                    const Text('Relation', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: ['Father', 'Husband', 'Guardian'].contains(_relation) ? _relation : 'Father',
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.family_restroom_outlined, color: AppColors.maroon, size: 20),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.maroon.withValues(alpha: 0.2))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.maroon.withValues(alpha: 0.2))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.maroon, width: 1.8)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Father', child: Text('Father')),
                        DropdownMenuItem(value: 'Husband', child: Text('Husband')),
                        DropdownMenuItem(value: 'Guardian', child: Text('Guardian')),
                      ],
                      onChanged: (val) => setState(() => _relation = val ?? 'Father'),
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: "Father's / Guardian Name",
                      controller: _fatherNameController,
                      prefixIcon: Icons.person_outline,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Father/Guardian name is required' : null,
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'Residential Address',
                      controller: _addressController,
                      maxLines: 2,
                      prefixIcon: Icons.location_on_outlined,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Section 2: Bank Details
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.account_balance_outlined, color: AppColors.maroon, size: 20),
                        SizedBox(width: 8),
                        Text(
                          '2. Bank Account Details',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.maroon),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'Account Number',
                      controller: _accountNoController,
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.credit_card_outlined,
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'Bank Name',
                      controller: _bankNameController,
                      prefixIcon: Icons.account_balance_outlined,
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'Bank Branch',
                      controller: _bankBranchController,
                      prefixIcon: Icons.location_city_outlined,
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'IFSC Code',
                      controller: _ifscController,
                      prefixIcon: Icons.code_outlined,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Section 3: Identity & Document Upload Cards
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.upload_file_outlined, color: AppColors.maroon, size: 20),
                        SizedBox(width: 8),
                        Text(
                          '3. Document Proofs & Uploads',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.maroon),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'Aadhaar Number',
                      hint: '12-digit Aadhaar Number',
                      controller: _aadhaarNoController,
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.badge_outlined,
                    ),
                    const SizedBox(height: 14),
                    ProfileFormField(
                      label: 'PAN Number',
                      hint: '10-digit PAN (e.g. ABCDE1234F)',
                      controller: _panNoController,
                      prefixIcon: Icons.credit_card,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Document Upload Cards
            KycDocumentUploadCard(
              title: 'Aadhaar Card (Front Image)',
              subtitle: 'Upload clear front view of Aadhaar Card',
              status: _aadhaarFrontFile != null ? 'Pending' : _kycModel.aadhaarStatus,
              icon: Icons.badge_outlined,
              selectedFile: _aadhaarFrontFile,
              networkUrl: _kycModel.aadhaarFrontUrl.isNotEmpty ? _kycModel.aadhaarFrontUrl : null,
              onFileSelected: (file) => setState(() => _aadhaarFrontFile = file),
            ),
            const SizedBox(height: 14),

            KycDocumentUploadCard(
              title: 'Aadhaar Card (Back Image)',
              subtitle: 'Upload clear back view with address',
              status: _aadhaarBackFile != null ? 'Pending' : _kycModel.aadhaarStatus,
              icon: Icons.badge_outlined,
              selectedFile: _aadhaarBackFile,
              networkUrl: _kycModel.aadhaarBackUrl.isNotEmpty ? _kycModel.aadhaarBackUrl : null,
              onFileSelected: (file) => setState(() => _aadhaarBackFile = file),
            ),
            const SizedBox(height: 14),

            KycDocumentUploadCard(
              title: 'PAN Card Image',
              subtitle: 'Upload clear front view of PAN Card',
              status: _panImageFile != null ? 'Pending' : _kycModel.panStatus,
              icon: Icons.credit_card_outlined,
              selectedFile: _panImageFile,
              networkUrl: _kycModel.panImageUrl.isNotEmpty ? _kycModel.panImageUrl : null,
              onFileSelected: (file) => setState(() => _panImageFile = file),
            ),
            const SizedBox(height: 14),

            KycDocumentUploadCard(
              title: 'Profile Picture / Photo',
              subtitle: 'Upload passport size photo',
              status: _profilePicFile != null ? 'Uploaded' : 'Verified',
              icon: Icons.person_pin_outlined,
              selectedFile: _profilePicFile,
              networkUrl: _kycModel.profilePictureUrl.isNotEmpty ? _kycModel.profilePictureUrl : null,
              onFileSelected: (file) => setState(() => _profilePicFile = file),
            ),
            const SizedBox(height: 14),

            KycDocumentUploadCard(
              title: 'Signature Specimen',
              subtitle: 'Upload specimen signature photo',
              status: _signatureFile != null ? 'Uploaded' : 'Not Uploaded',
              icon: Icons.draw_outlined,
              selectedFile: _signatureFile,
              networkUrl: _kycModel.signatureUrl.isNotEmpty ? _kycModel.signatureUrl : null,
              onFileSelected: (file) => setState(() => _signatureFile = file),
            ),
            const SizedBox(height: 22),

            // Submit Button
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.maroon,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _isSubmitting ? null : _submitKyc,
              icon: _isSubmitting
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.send_rounded),
              label: Text(
                _isSubmitting ? 'Submitting Documents...' : 'Submit KYC Documents for Verification',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
