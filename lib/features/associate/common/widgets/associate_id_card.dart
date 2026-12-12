import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../../core/theme/app_theme.dart';
import '../../profile/models/associate_profile_model.dart';
import '../../profile/services/associate_profile_service.dart';

class AssociateIdCard extends StatefulWidget {
  const AssociateIdCard({super.key});

  @override
  State<AssociateIdCard> createState() => _AssociateIdCardState();
}

class _AssociateIdCardState extends State<AssociateIdCard> {
  AssociateProfileModel? _profile;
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
      _sessionUserId = userId ?? 'AS-10294';

      final profileData = await AssociateProfileService.fetchProfile();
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
        : (_sessionUserId.isNotEmpty ? _sessionUserId : 'avir');

    final associateId = (_profile != null && _profile!.loginId.trim().isNotEmpty)
        ? _profile!.loginId
        : (_sessionUserId.isNotEmpty ? _sessionUserId : 'AS-10294');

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
                    'Associate',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                // Bottom Single Line Text: ID: AS-10294 | Adi Shakti Partner
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'ID: $associateId | Adi Shakti Partner',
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
