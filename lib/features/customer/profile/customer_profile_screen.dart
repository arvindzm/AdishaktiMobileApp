import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../core/storage/session_storage.dart';
import '../../../core/theme/app_theme.dart';

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key});

  static Future<(String, String, String)> _who() async {
    final id = (await SessionStorage.getUserId())?.trim() ?? '';
    final name = (await SessionStorage.getUserName())?.trim() ?? '';
    final email = (await SessionStorage.getUserEmail())?.trim() ?? '';
    return (id, name, email);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        leading: Padding(
          padding: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: AppColors.goldSoft, shape: BoxShape.circle, border: Border.all(color: AppColors.gold.withValues(alpha: 0.5))),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.maroon),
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
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
        children: [
          FutureBuilder<(String, String, String)>(
            future: _who(),
            builder: (context, snapshot) {
              final d = snapshot.data ?? ('', '', '');
              final name = d.$2.isNotEmpty ? d.$2 : (d.$1.isNotEmpty ? d.$1 : 'Customer User');
              final parts = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
              final ini = parts.isEmpty ? 'C' : parts.length == 1 ? parts.first[0] : '${parts.first[0]}${parts.last[0]}';
              return Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: AppColors.heroGradient,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
                  boxShadow: [BoxShadow(color: AppColors.maroon.withValues(alpha: 0.3), blurRadius: 22, offset: const Offset(0, 10))],
                ),
                child: Stack(children: [
                  Positioned(right: -40, top: -50, child: _ring(150)),
                  Positioned(left: -30, bottom: -60, child: _ring(110)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
                    child: Column(children: [
                      Container(
                        width: 86,
                        height: 86,
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [AppColors.goldLight, AppColors.gold, AppColors.goldDark])),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.deepMaroon),
                          child: Text(ini.toUpperCase(), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: AppColors.goldLight)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white)),
                      const SizedBox(height: 8),
                      Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 6, children: [
                        _chip(Icons.verified_rounded, 'Verified Customer'),
                        if (d.$1.isNotEmpty) _chip(Icons.badge_outlined, 'ID: ${d.$1}'),
                      ]),
                    ]),
                  ),
                ]),
              );
            },
          ),
          const SizedBox(height: 18),
          _label('ACCOUNT'),
          _card([
            _tile(context, Icons.manage_accounts_rounded, 'Update Profile', 'Name, mobile, address and photo', '/customer/profile/update'),
            _tile(context, Icons.lock_reset_rounded, 'Change Password', 'Keep your account secure', '/customer/profile/change-password'),
          ]),
          const SizedBox(height: 16),
          _label('MY PROPERTY'),
          _card([
            _tile(context, Icons.receipt_long_rounded, 'Booking Details', 'Your plots, payments and dues', '/customer/module/Reports/Booking%20Details'),
            _tile(context, Icons.grid_view_rounded, 'Plot Availability', 'See available plots by site', '/customer/module/Reports/Plot%20Availability'),
          ]),
          const SizedBox(height: 16),
          _label('HELP'),
          _card([
            _tile(context, Icons.support_agent_rounded, 'Help & Support', 'Contact the Adi Shakti office for any help', null),
          ]),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.red,
              side: BorderSide(color: AppColors.red.withValues(alpha: 0.5)),
              minimumSize: const Size(0, 50),
            ),
            onPressed: () async {
              await SessionStorage.clear();
              if (context.mounted) context.go('/');
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  static Widget _ring(double s) => Container(
    width: s,
    height: s,
    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.gold.withValues(alpha: 0.15), width: 18)),
  );

  static Widget _chip(IconData i, String t) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.gold.withValues(alpha: 0.5))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(i, size: 13, color: AppColors.gold),
      const SizedBox(width: 5),
      Text(t, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.goldLight)),
    ]),
  );

  static Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Row(children: [
      Container(width: 14, height: 2, color: AppColors.gold),
      const SizedBox(width: 6),
      Text(t, style: const TextStyle(fontSize: 10.5, letterSpacing: 1.5, fontWeight: FontWeight.w900, color: AppColors.goldDark)),
    ]),
  );

  static Widget _card(List<Widget> kids) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
      boxShadow: [BoxShadow(color: AppColors.deepMaroon.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 5))],
    ),
    child: Column(children: [
      for (var i = 0; i < kids.length; i++) ...[if (i > 0) const Divider(height: 1, indent: 66), kids[i]],
    ]),
  );

  static Widget _tile(BuildContext context, IconData i, String t, String s, String? path) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    leading: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: AppColors.goldSoft, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.gold.withValues(alpha: 0.45))),
      child: Icon(i, color: AppColors.maroon, size: 20),
    ),
    title: Text(t),
    subtitle: Text(s),
    trailing: path == null ? null : const Icon(Icons.chevron_right_rounded, color: AppColors.goldDark),
    onTap: path == null ? null : () => context.push(path),
  );
}
