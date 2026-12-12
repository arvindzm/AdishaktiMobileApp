import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../accounts_payout/screens/advance_payment_list_screen.dart';
import '../accounts_payout/screens/payout_ledger_screen.dart';
import '../accounts_payout/screens/payout_report_screen.dart';
import '../accounts_payout/screens/payout_request_screen.dart';
import '../business_bookings/screens/booking_list_screen.dart';
import '../business_bookings/screens/business_report_screen.dart';
import '../business_bookings/screens/plot_availability_screen.dart';
import '../common/widgets/associate_bottom_nav_bar.dart';
import '../common/widgets/associate_drawer.dart';
import '../profile/screens/associate_change_password_screen.dart';
import '../profile/screens/associate_kyc_documents_screen.dart';
import '../profile/screens/associate_update_profile_screen.dart';
import '../team/screens/associate_binary_tree_view_screen.dart';
import '../team/screens/associate_direct_list_screen.dart';
import '../team/screens/associate_downline_list_screen.dart';
import '../team/screens/associate_registration_screen.dart';
import '../team/screens/associate_tree_view_screen.dart';

class AssociateModuleScreen extends StatelessWidget {
  const AssociateModuleScreen({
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
                  context.go('/associate');
                }
              },
            ),
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => context.go('/associate'),
            icon: const Icon(Icons.dashboard_outlined),
            tooltip: 'Dashboard',
          ),
        ],
      ),
      drawer: const AssociateDrawer(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header category tag
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.gold),
                ),
                child: Text(
                  'Associate Portal > $cleanCategory',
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

              // Render corresponding screen view
              _buildViewContent(context, cleanTitle),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AssociateBottomNavBar(),
    );
  }

  Widget _buildViewContent(BuildContext context, String title) {
    switch (title) {
      case 'Update Profile':
        return const AssociateUpdateProfileScreen();
      case 'KYC Documents':
        return const AssociateKycDocumentsScreen();
      case 'Change Password':
        return const AssociateChangePasswordScreen();
      case 'Associate Registration':
        return const AssociateRegistrationScreen();
      case 'Direct List':
        return const AssociateDirectListScreen();
      case 'Downline List':
        return const AssociateDownlineListScreen();
      case 'Tree View':
        return const AssociateTreeViewScreen();
      case 'Binary Tree View':
        return const AssociateBinaryTreeViewScreen();
      case 'Booking List':
        return const BookingListScreen();
      case 'Business Report':
        return const BusinessReportScreen();
      case 'Plot Availability':
        return const PlotAvailabilityScreen();
      case 'Payout Request':
        return const PayoutRequestScreen();
      case 'Payout Ledger':
        return const PayoutLedgerScreen();
      case 'Payout Report':
        return const PayoutReportScreen();
      case 'Advance Payment List':
        return const AdvancePaymentListScreen();
      default:
        return _buildGenericModulePlaceholder(context, title);
    }
  }

  Widget _buildGenericModulePlaceholder(BuildContext context, String title) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.construction_outlined, size: 42, color: AppColors.maroon),
            const SizedBox(height: 12),
            Text('$title Module', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('This section is integrated into the Associate Portal drawer navigation.'),
          ],
        ),
      ),
    );
  }
}
