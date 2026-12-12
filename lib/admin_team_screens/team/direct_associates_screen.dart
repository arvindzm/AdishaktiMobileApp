import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../admin_team_models/team_model.dart';
import '../../../admin_team_services/team_service.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../features/admin/common/widgets/admin_drawer.dart';

class DirectAssociatesScreen extends StatefulWidget {
  const DirectAssociatesScreen({super.key});

  @override
  State<DirectAssociatesScreen> createState() => _DirectAssociatesScreenState();
}

class _DirectAssociatesScreenState extends State<DirectAssociatesScreen> {
  final TextEditingController _associateIdCtrl = TextEditingController(text: 'AS-10001');
  final TextEditingController _searchCtrl = TextEditingController();
  final int _currentNavIndex = 2;

  bool _isLoading = false;
  String? _errorMessage;
  List<AssociateNode> _directsList = [];

  @override
  void initState() {
    super.initState();
    _loadDirectAssociates();
  }

  @override
  void dispose() {
    _associateIdCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDirectAssociates() async {
    final queryId = _associateIdCtrl.text.trim();
    if (queryId.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter an Associate ID.';
        _directsList = [];
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await TeamService.fetchDirectAssociates(queryId);
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _directsList = list;
        if (list.isEmpty) {
          _errorMessage = 'No direct associates found for ID "$queryId".';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load direct associates: ${e.toString()}';
        _directsList = [];
      });
    }
  }

  void _showAssociateDetailsModal(AssociateNode item) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                          Text('ID: ${item.associateId} • Leg: ${item.legPosition}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(modalContext)),
                  ],
                ),
                const SizedBox(height: 14),
                ListTile(
                  leading: const Icon(Icons.phone_outlined, color: AppColors.maroon),
                  title: Text('+91 ${item.mobile}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Joined: ${item.joiningDate}'),
                ),
                ListTile(
                  leading: const Icon(Icons.badge_outlined, color: AppColors.maroon),
                  title: Text('Designation: ${item.designation}'),
                  subtitle: Text('Sponsor: ${item.sponsorName} (${item.sponsorId})'),
                ),
                ListTile(
                  leading: const Icon(Icons.groups_outlined, color: AppColors.maroon),
                  title: Text('Direct Team: ${item.totalDirects} | Downline: ${item.totalDownline}'),
                  subtitle: Text('Account Status: ${item.status}'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.toLowerCase();
    final filtered = _directsList.where((item) =>
      item.name.toLowerCase().contains(query) ||
      item.associateId.toLowerCase().contains(query) ||
      item.mobile.contains(query) ||
      item.legPosition.toLowerCase().contains(query)
    ).toList();

    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: Builder(
          builder: (builderContext) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.text, size: 28),
            onPressed: () => Scaffold.of(builderContext).openDrawer(),
          ),
        ),
        title: Row(
          children: [
            Image.asset(
              AppAssets.logo,
              height: 40,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.home_work_rounded,
                color: AppColors.maroon,
                size: 28,
              ),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Direct Associates',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26),
            onPressed: () => context.go('/notifications'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            // Page Heading
            const Text(
              'Direct Associates',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              'Directly sponsored team members and frontline associate list',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 16),

            // Search Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(
                      color: AppColors.maroon,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.person, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Filter Direct Associates',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _associateIdCtrl,
                            decoration: InputDecoration(
                              hintText: 'Enter Associate ID (e.g. AS-10001)',
                              prefixIcon: const Icon(Icons.badge_outlined, color: AppColors.maroon),
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.maroon,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _loadDirectAssociates,
                          child: const Text('Get Details', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Filter Text Input for Directs List
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search direct associates by name or ID...',
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.maroon),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear, size: 18), onPressed: () => setState(() => _searchCtrl.clear()))
                    : null,
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
              ),
            ),
            const SizedBox(height: 16),

            // Direct List Content
            if (_isLoading)
              const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
            else if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(16)),
                child: Column(
                  children: [
                    const Icon(Icons.group_off_rounded, size: 48, color: AppColors.muted),
                    const SizedBox(height: 8),
                    Text(_errorMessage ?? 'No direct associates found.', style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.bold)),
                  ],
                ),
              )
            else
              ...filtered.map((item) {
                final statusBg = item.status == 'Active' ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2);
                final statusTextColor = item.status == 'Active' ? const Color(0xFF15803D) : const Color(0xFFB91C1C);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(14),
                    leading: CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.cream,
                      child: Text(
                        item.name.substring(0, item.name.length >= 2 ? 2 : 1).toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon),
                      ),
                    ),
                    title: Row(
                      children: [
                        Expanded(child: Text('${item.name} (${item.associateId})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5))),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(8)),
                          child: Text(item.status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusTextColor)),
                        ),
                      ],
                    ),
                    subtitle: Text('Leg: ${item.legPosition} • Joined: ${item.joiningDate}\nDesignation: ${item.designation}'),
                    isThreeLine: true,
                    trailing: IconButton(
                      icon: const Icon(Icons.info_outline_rounded, color: AppColors.maroon),
                      onPressed: () => _showAssociateDetailsModal(item),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}
