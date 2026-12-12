import 'package:material_ui/material_ui.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../admin/common/widgets/admin_drawer.dart';
import '../../profile/services/associate_profile_service.dart';
import '../../../../admin_associate_models/associate_model.dart';
import '../../../../admin_associate_services/associate_service.dart';

  /// Name + ID of the LOGGED-IN associate (from his own registration record).
Future<DrawerIdentity> _loadIdentity() async {
    final id = ((await SessionStorage.getUserId()) ?? '').trim().toUpperCase();
    var name = ((await SessionStorage.getUserName()) ?? '').trim();
    var email = '';
    var loginId = id;

    // 1. Profile API (uses my login token)
    try {
      final p = await AssociateProfileService.fetchProfile();
      final full = '${p.firstName} ${p.lastName}'.trim();
      if (full.isNotEmpty) name = full;
      if (p.loginId.trim().isNotEmpty) loginId = p.loginId.trim().toUpperCase();
      email = p.email;
    } catch (_) {}

    // 2. My own record by ID (exact match only)
    if (name.isEmpty || name.toUpperCase() == id) {
      try {
        final r = await AssociateService.fetchAssociateById(id);
        if (r != null && (r.loginId.trim().isEmpty || r.loginId.trim().toUpperCase() == id) && r.fullName.trim().isNotEmpty) {
          name = r.fullName.trim();
        }
      } catch (_) {}
    }

    // 3. Find me in the associate lists (exact ID match)
    if (name.isEmpty || name.toUpperCase() == id) {
      try {
        final lists = await Future.wait([
          AssociateService.fetchLevelAssociates().catchError((_) => <AssociateRecord>[]),
          AssociateService.fetchDirectAssociates().catchError((_) => <AssociateRecord>[]),
        ]);
        for (final list in lists) {
          for (final a in list) {
            if (a.loginId.trim().toUpperCase() == id && a.fullName.trim().isNotEmpty) {
              name = a.fullName.trim();
            }
          }
        }
      } catch (_) {}
    }

    final hasName = name.isNotEmpty && name.toUpperCase() != id;
    if (hasName) await SessionStorage.saveUserName(name);
    return DrawerIdentity(name: hasName ? name : 'Associate', id: loginId, email: email);
  }

class AssociateDrawer extends StatelessWidget {
  const AssociateDrawer({super.key});

  static const _groups = [
    PremiumDrawerGroup(
      icon: Icons.person_outline_rounded,
      title: 'My Profile',
      items: [
        PremiumDrawerItem(icon: Icons.person_pin_outlined, title: 'Update Profile', path: '/associate/profile/update'),
        PremiumDrawerItem(icon: Icons.verified_user_outlined, title: 'KYC Documents', path: '/associate/profile/kyc'),
        PremiumDrawerItem(icon: Icons.lock_outline_rounded, title: 'Change Password', path: '/associate/profile/change-password'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.groups_outlined,
      title: 'My Team',
      items: [
        PremiumDrawerItem(icon: Icons.person_add_alt_1_outlined, title: 'Associate Registration', path: '/associate/team/registration'),
        PremiumDrawerItem(icon: Icons.format_list_bulleted_rounded, title: 'Direct List', path: '/associate/team/direct'),
        PremiumDrawerItem(icon: Icons.account_tree_outlined, title: 'Downline List', path: '/associate/team/downline'),
        PremiumDrawerItem(icon: Icons.lan_outlined, title: 'Tree View', path: '/associate/team/tree'),
        PremiumDrawerItem(icon: Icons.schema_outlined, title: 'Binary Tree View', path: '/associate/team/binary-tree'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.business_center_outlined,
      title: 'Business & Bookings',
      items: [
        PremiumDrawerItem(icon: Icons.book_online_outlined, title: 'Booking List', path: '/associate/business/booking-list'),
        PremiumDrawerItem(icon: Icons.analytics_outlined, title: 'Business Report', path: '/associate/business/business-report'),
        PremiumDrawerItem(icon: Icons.grid_view_outlined, title: 'Plot Availability', path: '/associate/business/plot-availability'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Account & Payout',
      items: [
        PremiumDrawerItem(icon: Icons.payments_outlined, title: 'Payout Request', path: '/associate/payout/request'),
        PremiumDrawerItem(icon: Icons.receipt_long_outlined, title: 'Payout Ledger', path: '/associate/payout/ledger'),
        PremiumDrawerItem(icon: Icons.summarize_outlined, title: 'Payout Report', path: '/associate/payout/report'),
        PremiumDrawerItem(icon: Icons.price_check_outlined, title: 'Advance Payment List', path: '/associate/payout/advance-list'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.settings_outlined,
      title: 'Settings',
      items: [
        PremiumDrawerItem(icon: Icons.manage_accounts_outlined, title: 'Account Settings', path: '/settings'),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return const PremiumAppDrawer(
      roleLabel: 'ASSOCIATE',
      dashboardPath: '/associate',
      footerLabel: 'Ādi Shakti Associate • v1.0.0',
      fallbackName: 'Associate',
      groups: _groups,
      loadIdentity: _loadIdentity,
    );
  }
}
