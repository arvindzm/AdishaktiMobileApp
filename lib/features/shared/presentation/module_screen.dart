import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/offer_carousel_slider.dart';

class ModuleScreen extends StatelessWidget {
  const ModuleScreen({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final cleanTitle = Uri.decodeComponent(title);
    return Scaffold(
      appBar: AppBar(
        title: Text(cleanTitle),
        leading: Padding(
          padding: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
          child: Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Color(0xFFF6F0E8),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.text),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/admin');
                }
              },
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Auto-Sliding Offer Banner
          const OfferCarouselSlider(category: 'earnings'),
          const SizedBox(height: 18),

          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.6)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.construction_outlined, size: 36, color: AppColors.maroon),
              const SizedBox(height: 12),
              Text('$cleanTitle module', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.maroon)),
              const SizedBox(height: 8),
              const Text('This screen is a working navigation placeholder. We will build the full form/list for this module step by step.'),
            ]),
          ),
          const SizedBox(height: 20),
          const Card(child: ListTile(leading: Icon(Icons.info_outline), title: Text('Demo screen'), subtitle: Text('Real records need an API/database connection.'))),
          const SizedBox(height: 20),
          FilledButton.icon(onPressed: () => context.go('/admin'), icon: const Icon(Icons.dashboard_outlined), label: const Text('Back to Admin Dashboard')),
          TextButton(onPressed: () => context.go('/customer'), child: const Text('Open Customer Home')),
        ],
      ),
    );
  }
}
