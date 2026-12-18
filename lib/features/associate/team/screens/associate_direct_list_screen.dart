import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/associate_team_member_model.dart';
import '../services/associate_team_service.dart';
import '../widgets/team_data_table.dart';
import '../widgets/team_search_filter_bar.dart';

class AssociateDirectListScreen extends StatefulWidget {
  const AssociateDirectListScreen({super.key});

  @override
  State<AssociateDirectListScreen> createState() => _AssociateDirectListScreenState();
}

class _AssociateDirectListScreenState extends State<AssociateDirectListScreen> {
  final _searchController = TextEditingController();
  List<AssociateTeamMemberModel> _allMembers = [];
  List<AssociateTeamMemberModel> _filteredMembers = [];

  String _searchQuery = '';
  String _selectedStatus = 'All';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final list = await AssociateTeamService.fetchDirect(force: true);
    if (!mounted) return;
    setState(() {
      _allMembers = List.from(list);
      _isLoading = false;
    });
    _applyFilters();
  }

  void _applyFilters() {
    final query = _searchQuery.trim().toLowerCase();

    setState(() {
      _filteredMembers = _allMembers.where((m) {
        final matchesSearch = query.isEmpty ||
            m.associateId.toLowerCase().contains(query) ||
            m.memberName.toLowerCase().contains(query) ||
            m.mobile.contains(query);

        final matchesStatus = _selectedStatus == 'All' ||
            m.status.toLowerCase() == _selectedStatus.toLowerCase();

        return matchesSearch && matchesStatus;
      }).toList();
    });
  }

  Widget _headerCard({required IconData icon, required String title, required String subtitle, String? badge}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
        boxShadow: [BoxShadow(color: AppColors.maroon.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.6)),
            ),
            child: Icon(icon, color: AppColors.goldLight, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.3, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          if (badge != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.goldLight, AppColors.gold]),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              child: Text(
                badge,
                style: const TextStyle(color: AppColors.deepMaroon, fontSize: 11.5, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _headerCard(
            icon: Icons.groups_rounded,
            title: 'Direct Associates List',
            subtitle: 'Directly sponsored associates registered under your sponsor code.',
          ),
          const SizedBox(height: 14),

          // Search & Filter Bar
          TeamSearchFilterBar(
            searchController: _searchController,
            hintText: 'Search Direct Associate ID, Name or Mobile...',
            onSearchChanged: (val) {
              _searchQuery = val;
              _applyFilters();
            },
            selectedStatus: _selectedStatus,
            onStatusChanged: (status) {
              if (status != null) {
                _selectedStatus = status;
                _applyFilters();
              }
            },
            onRefresh: _loadData,
            totalCount: _filteredMembers.length,
          ),
          const SizedBox(height: 16),

          // Table / List
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: AppColors.maroon),
              ),
            )
          else
            TeamDataTable(
              members: _filteredMembers,
              isDownlineView: false,
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
