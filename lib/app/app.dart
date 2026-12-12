import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../core/theme/app_theme.dart';
import 'routes/app_router.dart';

/// Lets services show a SnackBar from anywhere (e.g. a new notification)
final GlobalKey<ScaffoldMessengerState> appMessengerKey = GlobalKey<ScaffoldMessengerState>();

class AdiShaktiApp extends StatelessWidget {
  const AdiShaktiApp({super.key});

  @override
  Widget build(BuildContext context) {
    final GoRouter router = AppRouter.router;

    return MaterialApp.router(
      title: 'Adi Shakti Business App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      scaffoldMessengerKey: appMessengerKey,
    );
  }
}
