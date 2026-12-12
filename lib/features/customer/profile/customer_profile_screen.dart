import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../core/storage/session_storage.dart';
import '../../../core/theme/app_theme.dart';

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key});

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
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const CircleAvatar(
            radius: 42,
            backgroundColor: AppColors.cream,
            child: Icon(Icons.person, size: 48, color: AppColors.maroon),
          ),
          const SizedBox(height: 12),

          FutureBuilder<String?>(
            future: SessionStorage.getUserId(),
            builder: (context, snapshot) {
              final name = (snapshot.data != null && snapshot.data!.trim().isNotEmpty)
                  ? snapshot.data!
                  : 'Customer User';
              return Column(
                children: [
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  const Text(
                    'Verified Customer Account',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          const ListTile(leading: Icon(Icons.phone_outlined), title: Text('Mobile number'), subtitle: Text('Not connected to a real account')),
          const ListTile(leading: Icon(Icons.email_outlined), title: Text('Email address'), subtitle: Text('Not connected to a real account')),
          const ListTile(leading: Icon(Icons.support_agent), title: Text('Help & Support'), subtitle: Text('Contact support when API is connected')),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () async {
              await SessionStorage.clear();
              if (context.mounted) context.go('/');
            },
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
