import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class PayoutEmptyState extends StatelessWidget {
  const PayoutEmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.account_balance_wallet_outlined,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          children: [
            Icon(icon, size: 54, color: AppColors.maroon.withValues(alpha: 0.4)),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.maroon),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
