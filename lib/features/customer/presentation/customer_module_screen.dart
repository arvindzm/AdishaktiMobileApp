import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../common/widgets/customer_drawer.dart';
import '../profile/screens/customer_change_password_screen.dart';
import '../profile/screens/customer_update_profile_screen.dart';
import '../reports/screens/customer_booking_details_screen.dart';
import '../reports/screens/customer_plot_availability_screen.dart';

class CustomerModuleScreen extends StatelessWidget {
  const CustomerModuleScreen({
    super.key,
    required this.category,
    required this.title,
  });

  final String category;
  final String title;

  @override
  Widget build(BuildContext context) {
    final cleanCategory = Uri.decodeComponent(category);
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
              color: Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.text),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/customer');
                }
              },
            ),
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => context.go('/customer'),
            icon: const Icon(Icons.dashboard_outlined),
            tooltip: 'Dashboard',
          ),
        ],
      ),
      drawer: const CustomerDrawer(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category tag
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.gold),
                ),
                child: Text(
                  'Customer Portal > $cleanCategory',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.maroon,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                cleanTitle,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 16),

              // Render corresponding view
              _buildViewContent(context, cleanTitle),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildViewContent(BuildContext context, String title) {
    switch (title) {
      case 'Update Profile':
        return const CustomerUpdateProfileScreen();
      case 'Change Password':
        return const CustomerChangePasswordScreen();
      case 'Booking Details':
        return const CustomerBookingDetailsScreen();
      case 'Plot Availability':
        return const CustomerPlotAvailabilityScreen();
      default:
        return _buildGenericPlaceholder(context, title);
    }
  }

  Widget _buildGenericPlaceholder(BuildContext context, String title) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.home_work_outlined, size: 42, color: AppColors.maroon),
            const SizedBox(height: 12),
            Text('$title Section', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Integrated into Customer Portal.'),
          ],
        ),
      ),
    );
  }
}
