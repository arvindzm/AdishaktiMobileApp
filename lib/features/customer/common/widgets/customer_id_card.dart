import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../../core/theme/app_theme.dart';
import '../../profile/models/customer_profile_model.dart';
import '../../profile/services/customer_profile_service.dart';

class CustomerIdCard extends StatefulWidget {
  const CustomerIdCard({super.key});

  @override
  State<CustomerIdCard> createState() => _CustomerIdCardState();
}

class _CustomerIdCardState extends State<CustomerIdCard> {
  CustomerProfileModel? _profile;
  String _sessionUserId = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    setState(() => _isLoading = true);
    try {
      final userId = await SessionStorage.getUserId();
      _sessionUserId = userId ?? 'CUST-1001';

      final profileData = await CustomerProfileService.fetchProfile();
      if (!mounted) return;

      setState(() {
        _profile = profileData;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final fullName = (_profile != null && _profile!.fullName.trim().isNotEmpty)
        ? _profile!.fullName
        : (_sessionUserId.isNotEmpty ? _sessionUserId : 'Customer');

    final customerId = (_profile != null && _profile!.customerId.trim().isNotEmpty)
        ? _profile!.customerId
        : (_sessionUserId.isNotEmpty ? _sessionUserId : 'CUST-1001');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF380808), Color(0xFF551414)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: _isLoading
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(color: AppColors.gold),
              ),
            )
          : Column(
              children: [
                // Bigger Circular Photo Avatar Box
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.gold, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(8),
                  child: Image.asset(
                    AppAssets.logo,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.person,
                      color: AppColors.maroon,
                      size: 48,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // User Name Below Photo Avatar
                Text(
                  fullName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 6),

                // Role Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF866825),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Customer',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                // Bottom Single Line Text: ID: CUST-1001 | Adi Shakti Customer
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'ID: $customerId | Adi Shakti Customer',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFD4AF37),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
