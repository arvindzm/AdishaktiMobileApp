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

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Card
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
            ),
            child: const Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.format_list_bulleted_outlined, color: AppColors.maroon, size: 22),
                      SizedBox(width: 10),
                      Text(
                        'Direct Associates List',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.maroon),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Directly sponsored associates registered under your sponsor code.',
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
