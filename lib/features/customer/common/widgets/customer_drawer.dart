import 'package:material_ui/material_ui.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../admin/common/widgets/admin_drawer.dart';
import '../../profile/services/customer_profile_service.dart';

Future<DrawerIdentity> _loadCustomerIdentity() async {
  String name = (await SessionStorage.getUserName() ?? '').trim();
  String email = (await SessionStorage.getUserEmail() ?? '').trim();
  String code = (await SessionStorage.getUserCode() ?? '').trim();

  try {
    final profile = await CustomerProfileService.fetchProfile();
    final pName = profile.fullName.trim();
    final pEmail = profile.email.trim();
    final pCode = profile.customerId.trim();

    if (pName.isNotEmpty) {
      name = pName;
      await SessionStorage.saveUserName(pName);
    }
    if (pEmail.isNotEmpty) {
      email = pEmail;
      await SessionStorage.saveUserEmail(pEmail);
    }
    if (pCode.isNotEmpty) {
      code = pCode;
      await SessionStorage.saveUserCode(pCode);
    }
  } catch (_) {}

  if (name.isEmpty) {
    final fallbackId = await SessionStorage.getUserId();
    name = (fallbackId != null && fallbackId.trim().isNotEmpty) ? fallbackId.trim() : 'Customer';
  }
  if (email.isEmpty) {
    final fallbackEmail = await SessionStorage.getUserId();
    if (fallbackEmail != null && fallbackEmail.contains('@')) {
      email = fallbackEmail.trim();
    }
  }
  if (code.isEmpty) {
    final fallbackId = await SessionStorage.getUserId();
    if (fallbackId != null && !fallbackId.contains('@')) {
      code = fallbackId.trim();
    }
  }

  return DrawerIdentity(name: name, id: code, email: email);
}

class CustomerDrawer extends StatelessWidget {
  const CustomerDrawer({super.key});

  static const _groups = [
    PremiumDrawerGroup(
      icon: Icons.person_outline_rounded,
      title: 'My Profile',
      items: [
        PremiumDrawerItem(icon: Icons.person_pin_outlined, title: 'Update Profile', path: '/customer/profile/update'),
        PremiumDrawerItem(icon: Icons.lock_outline_rounded, title: 'Change Password', path: '/customer/profile/change-password'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.bar_chart_rounded,
      title: 'Reports',
      items: [
        PremiumDrawerItem(icon: Icons.receipt_long_outlined, title: 'Booking Details', path: '/customer/module/Reports/Booking%20Details'),
        PremiumDrawerItem(icon: Icons.grid_view_outlined, title: 'Plot Availability', path: '/customer/module/Reports/Plot%20Availability'),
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
      roleLabel: 'CUSTOMER',
      dashboardPath: '/customer',
      footerLabel: 'Ādi Shakti Customer • v1.0.0',
      fallbackName: 'Customer',
      groups: _groups,
      loadIdentity: _loadCustomerIdentity,
    );
  }
}
