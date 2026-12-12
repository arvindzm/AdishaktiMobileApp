import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';

class PremiumIdCard extends StatelessWidget {
  const PremiumIdCard({
    super.key,
    required this.fullName,
    required this.idNumber,
    required this.roleTitle,
    required this.bottomSubtitle,
    this.avatarUrl,
    this.isLoading = false,
  });

  final String fullName;
  final String idNumber;
  final String roleTitle;
  final String bottomSubtitle;
  final String? avatarUrl;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final cleanId = idNumber.replaceAll(RegExp(r'^ID:\s*'), '');
    final displayId = cleanId.isNotEmpty ? 'ID: $cleanId' : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF380808),
            Color(0xFF551414),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border.all(
          color: AppColors.gold,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: isLoading
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(color: AppColors.gold),
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Circular Logo Box matching Admin Header Card
                Container(
                  width: 84,
                  height: 84,
                  padding: const EdgeInsets.all(8),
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

                // Main Heading: Logged-in Full Name
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    fullName.trim().isNotEmpty ? fullName : 'Registered User',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ),
                if (displayId.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    displayId,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFD4AF37),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
                const SizedBox(height: 6),

                // Role Badge matching Admin styling
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF866825),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    roleTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                // Bottom Subtitle Text
                Text(
                  bottomSubtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFD4AF37),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
    );
  }
}
