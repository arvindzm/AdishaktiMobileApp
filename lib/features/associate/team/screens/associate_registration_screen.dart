import 'package:material_ui/material_ui.dart';
import '../services/associate_team_service.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../../core/theme/app_theme.dart';

class AssociateRegistrationScreen extends StatefulWidget {
  const AssociateRegistrationScreen({super.key});

  @override
  State<AssociateRegistrationScreen> createState() => _AssociateRegistrationScreenState();
}

class _AssociateRegistrationScreenState extends State<AssociateRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _sponsorCodeController = TextEditingController();
  final _sponsorNameController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _addressController = TextEditingController();
  final _aadhaarController = TextEditingController();

  String _designation = 'Consultant (5%)';
  String _placementLeg = 'Left Leg';
  bool _isSubmitting = false;

  final List<String> _designationMaster = const [
    'Junior Consultant (4%)',
    'Consultant (5%)',
    'Senior Consultant (6%)',
    'Junior Sales Manager (7%)',
    'Sales Manager (8%)',
    'Sr. Sales Manager (9%)',
    'Team Sales Manager (10%)',
    'Sr. Team Sales Manager (11%)',
    'General Manager (12%)',
    'Sr. General Manager (13%)',
    'Vice President (14%)',
    'Senior Vice President (15%)',
    'Consultant President (16%)',
    'President (17%)',
    'Platinum (18%)',
    'Diamond (19%)',
    'Root (25%)',
  ];

  @override
  void initState() {
    super.initState();
    _loadSponsorDefaults();
  }

  @override
  void dispose() {
    _sponsorCodeController.dispose();
    _sponsorNameController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _mobileController.dispose();
    _addressController.dispose();
    _aadhaarController.dispose();
    super.dispose();
  }

  Future<void> _loadSponsorDefaults() async {
    final userId = await SessionStorage.getUserId() ?? '';
    if (!mounted) return;
    setState(() {
      _sponsorCodeController.text = userId;
      _sponsorNameController.text = 'You ($userId)';
    });
  }

  void _handleRegistration() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final result = await AssociateTeamService.register(
      sponsorId: _sponsorCodeController.text.trim(),
      sponsorName: _sponsorNameController.text.trim(),
      designation: _designation,
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      mobile: _mobileController.text.trim(),
      address: _addressController.text.trim(),
      aadhaar: _aadhaarController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    final isSuccess = result['success'] == true;
    final message = result['message']?.toString() ?? 'Registration failed.';
    final loginId = result['loginId']?.toString() ?? 'AS-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final tempPass = result['temporaryPassword']?.toString() ?? '';

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(isSuccess ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                color: isSuccess ? const Color(0xFF2F7D52) : const Color(0xFFB4232C), size: 28),
            const SizedBox(width: 10),
            Text(isSuccess ? 'Registration Successful!' : 'Registration Error'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Divider(),
            Text('Associate: ${_firstNameController.text} ${_lastNameController.text}'),
            Text('Designation / Rank: $_designation', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon)),
            Text('Sponsor ID: ${_sponsorCodeController.text}'),
            Text('Assigned ID: $loginId', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon)),
            if (tempPass.isNotEmpty)
              Text('Temporary Password: $tempPass', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFB7832F))),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              if (isSuccess) {
                _firstNameController.clear();
                _lastNameController.clear();
                _mobileController.clear();
                _addressController.clear();
                _aadhaarController.clear();
              }
            },
            child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon)),
          ),
        ],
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
            // Header Card
            Card(
              elevation: 3,
              shadowColor: AppColors.maroon.withValues(alpha: 0.10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.line),
              ),
              child: const Padding(
                padding: EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.all(Radius.circular(12))),
                          child: SizedBox(width: 40, height: 40, child: Icon(Icons.person_add_alt_1_outlined, color: AppColors.goldLight, size: 20)),
                        ),
                        SizedBox(width: 4),
                        SizedBox(width: 8),
                        Text(
                          'Register New Associate Member',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
                        ),
                      ],
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Fill in sponsor and partner details to register a new member with 17-level designation rank.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Form Inputs Card
            Card(
              elevation: 1.5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.line),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Personal Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon)),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _firstNameController,
                            decoration: const InputDecoration(
                              labelText: 'First Name *',
                              prefixIcon: Icon(Icons.person_outline, color: AppColors.maroon),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'First name is required' : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _lastNameController,
                            decoration: const InputDecoration(
                              labelText: 'Last Name',
                              prefixIcon: Icon(Icons.person_outline, color: AppColors.maroon),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _mobileController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Mobile Number *',
                        prefixIcon: Icon(Icons.phone_outlined, color: AppColors.maroon),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Mobile number is required';
                        if (v.trim().length < 10) return 'Enter valid 10-digit mobile number';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _addressController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Address / Location',
                        prefixIcon: Icon(Icons.location_on_outlined, color: AppColors.maroon),
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _aadhaarController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Aadhaar Card Number',
                        prefixIcon: Icon(Icons.badge_outlined, color: AppColors.maroon),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Sponsor & Placement Details Card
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
                    const Text('Sponsor & Leg Placement', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon)),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _sponsorCodeController,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      decoration: const InputDecoration(
                        labelText: 'Sponsor Code',
                        prefixIcon: Icon(Icons.badge_outlined, color: AppColors.maroon),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Sponsor code is required' : null,
                    ),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _sponsorNameController,
                      readOnly: true,
                      style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.muted),
                      decoration: const InputDecoration(
                        labelText: 'Sponsor Name',
                        prefixIcon: Icon(Icons.person_outline, color: AppColors.maroon),
                        filled: true,
                        fillColor: Color(0xFFFAF6F0),
                      ),
                    ),
                    const SizedBox(height: 14),

                    DropdownButtonFormField<String>(
                      initialValue: _placementLeg,
                      decoration: const InputDecoration(
                        labelText: 'Placement Leg',
                        prefixIcon: Icon(Icons.alt_route_outlined, color: AppColors.maroon),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Left Leg', child: Text('Left Leg')),
                        DropdownMenuItem(value: 'Right Leg', child: Text('Right Leg')),
                      ],
                      onChanged: (val) => setState(() => _placementLeg = val ?? 'Left Leg'),
                    ),
                    const SizedBox(height: 14),

                    DropdownButtonFormField<String>(
                      initialValue: _designation,
                      decoration: const InputDecoration(
                        labelText: 'Designation / Rank *',
                        prefixIcon: Icon(Icons.workspace_premium_outlined, color: AppColors.maroon),
                      ),
                      items: _designationMaster.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                      onChanged: (val) => setState(() => _designation = val ?? _designationMaster.first),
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
              onPressed: _isSubmitting ? null : _handleRegistration,
              icon: _isSubmitting
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.person_add_outlined),
              label: Text(
                _isSubmitting ? 'Registering Associate...' : 'Register Associate Partner',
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
