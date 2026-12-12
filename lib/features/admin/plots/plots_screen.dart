import 'package:material_ui/material_ui.dart';
import '../../../shared/widgets/properties_directory_widget.dart';
import '../common/widgets/admin_drawer.dart';

class PlotsScreen extends StatefulWidget {
  const PlotsScreen({super.key});

  @override
  State<PlotsScreen> createState() => _PlotsScreenState();
}

class _PlotsScreenState extends State<PlotsScreen> {
  final int _currentNavIndex = 1; // Properties tab is active (index 1)

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'Properties', icon: Icons.home_work_rounded),
      body: const SafeArea(
        child: PropertiesDirectoryWidget(),
      ),
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}
