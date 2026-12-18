import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/associate_team_member_model.dart';
import '../services/associate_team_service.dart';
import '../widgets/team_data_table.dart';
import '../widgets/team_search_filter_bar.dart';

class AssociateDownlineListScreen extends StatefulWidget {
  const AssociateDownlineListScreen({super.key});

  @override
  State<AssociateDownlineListScreen> createState() => _AssociateDownlineListScreenState();
}

class _AssociateDownlineListScreenState extends State<AssociateDownlineListScreen> {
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
    final list = await AssociateTeamService.fetchDownline(force: true);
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
            m.sponsorName.toLowerCase().contains(query) ||
            m.mobile.contains(query);

        final matchesStatus = _selectedStatus == 'All' ||
            m.status.toLowerCase() == _selectedStatus.toLowerCase();

        return matchesSearch && matchesStatus;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Card
          Card(
            elevation: 3,
            shadowColor: AppColors.maroon.withValues(alpha: 0.10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.line),
            ),
            child: const Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.all(Radius.circular(12))),
                        child: SizedBox(width: 40, height: 40, child: Icon(Icons.account_tree_outlined, color: AppColors.goldLight, size: 20)),
                      ),
                      SizedBox(width: 4),
                      SizedBox(width: 10),
                      Text(
                        'Downline Associates List',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Complete team hierarchy list across all levels in your organization.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Search & Filter Bar
          TeamSearchFilterBar(
            searchController: _searchController,
            hintText: 'Search Downline ID, Name, Sponsor or Mobile...',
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
              isDownlineView: true,
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
