import 'package:material_ui/material_ui.dart';
import '../../../shared/widgets/premium_page_header.dart';
import '../../admin/common/widgets/admin_drawer.dart';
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

  static const _heroScreens = {'Update Profile', 'Change Password', 'Tree View'};

  @override
  Widget build(BuildContext context) {
    final cleanCategory = Uri.decodeComponent(category);
    final cleanTitle = Uri.decodeComponent(title);

    return Scaffold(
      // Same top bar as the admin screens: ≡ menu, logo, title + portal pill, bell, avatar
      appBar: AdminPremiumAppBar(
        title: cleanTitle,
        icon: Icons.dashboard_customize_rounded,
        portalLabel: 'ASSOCIATE',
        profileRoleLabel: 'Associate',
        profileFallbackName: 'Associate',
        profileActions: const [
          PremiumProfileAction(Icons.verified_user_outlined, 'KYC Documents', 'Upload & check your KYC', '/associate/profile/kyc'),
          PremiumProfileAction(Icons.manage_accounts_outlined, 'Account Settings', 'Edit profile photo & change password', '/settings'),
          PremiumProfileAction(Icons.notifications_none_rounded, 'Notifications', 'Bookings, payouts & updates', '/notifications'),
        ],
      ),
      drawer: const AssociateDrawer(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Big page hero only where the screen has no header of its own
              // (others already show their own title card, so no double header).
              if (_heroScreens.contains(cleanTitle)) ...[
                PremiumPageHeader(title: cleanTitle, subtitle: 'Associate Portal  •  $cleanCategory', tag: 'ASSOCIATE PORTAL', icon: Icons.dashboard_customize_rounded),
                const SizedBox(height: 16),
              ],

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
