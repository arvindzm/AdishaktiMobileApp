import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/plot_model.dart';
import '../services/plot_inventory_service.dart';
import '../widgets/plot_filter_section.dart';
import '../widgets/plot_inventory_grid.dart';
import '../widgets/plot_summary_card.dart';

class PlotAvailabilityScreen extends StatefulWidget {
  const PlotAvailabilityScreen({super.key});

  @override
  State<PlotAvailabilityScreen> createState() => _PlotAvailabilityScreenState();
}

class _PlotAvailabilityScreenState extends State<PlotAvailabilityScreen> {
  List<PlotModel> _allPlots = [];
  List<PlotModel> _filteredPlots = [];
  bool _isLoading = true;

  String _activeStatusFilter = 'All';

  @override
  void initState() {
    super.initState();
    _loadInventory();
  }

  void _loadInventory() async {
    setState(() => _isLoading = true);
    final list = await PlotInventoryService.fetchPlotInventory();
    if (!mounted) return;
    setState(() {
      _allPlots = list;
      _filteredPlots = List.from(list);
      _isLoading = false;
    });
  }

  void _handleFilterApplied({
    required String site,
    required String sector,
    required String block,
    required String status,
  }) {
    setState(() {
      _activeStatusFilter = status == 'All Statuses' ? 'All' : status;
      _filteredPlots = _allPlots.where((p) {
        final matchesSite = site == 'All Sites' || p.siteName == site;
        final matchesSector = sector == 'All Sectors' || p.sector == sector;
        final matchesBlock = block == 'All Blocks' || p.block == block;
        final matchesStatus = status == 'All Statuses' || p.status.toLowerCase() == status.toLowerCase();

        return matchesSite && matchesSector && matchesBlock && matchesStatus;
      }).toList();
    });
  }

  void _handleReset() {
    setState(() {
      _activeStatusFilter = 'All';
      _filteredPlots = List.from(_allPlots);
    });
  }

  void _filterBySummaryCard(String statusKey) {
    setState(() {
      _activeStatusFilter = statusKey;
      if (statusKey == 'All') {
        _filteredPlots = List.from(_allPlots);
      } else {
        _filteredPlots = _allPlots
            .where((p) => p.status.toLowerCase() == statusKey.toLowerCase())
            .toList();
      }
    });
  }

  int _countByStatus(String statusKey) {
    if (statusKey == 'All') return _allPlots.length;
    return _allPlots.where((p) => p.status.toLowerCase() == statusKey.toLowerCase()).length;
  }

  Widget _legendChip(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.text),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(color: AppColors.maroon),
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Card with Adi Shakti Branding
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.grid_view_outlined, color: AppColors.maroon, size: 22),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Plot Inventory Availability Matrix',
                                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.maroon),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Real-time plot status grid & inventory lookup for Adi Shakti projects.',
                          style: TextStyle(color: AppColors.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.maroon,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_filteredPlots.length} Plots',
                      style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Filters Card
          PlotFilterSection(
            onFilterApplied: _handleFilterApplied,
            onReset: _handleReset,
          ),
          const SizedBox(height: 16),

          // Status Summary Cards Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 800 ? 6 : (constraints.maxWidth > 500 ? 3 : 2);
              final ratio = constraints.maxWidth > 800 ? 2.2 : (constraints.maxWidth > 500 ? 2.0 : 1.5);

              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: ratio,
                children: [
                  PlotSummaryCard(
                    title: 'Total Plots',
                    count: _countByStatus('All'),
                    color: const Color(0xFF475569),
                    icon: Icons.apps_rounded,
                    isSelected: _activeStatusFilter == 'All',
                    onTap: () => _filterBySummaryCard('All'),
                  ),
                  PlotSummaryCard(
                    title: 'Available',
                    count: _countByStatus('Available'),
                    color: const Color(0xFF16A34A),
                    icon: Icons.check_circle_outline_rounded,
                    isSelected: _activeStatusFilter == 'Available',
                    onTap: () => _filterBySummaryCard('Available'),
                  ),
                  PlotSummaryCard(
                    title: 'Booked',
                    count: _countByStatus('Booked'),
                    color: const Color(0xFF781C1C),
                    icon: Icons.home_rounded,
                    isSelected: _activeStatusFilter == 'Booked',
                    onTap: () => _filterBySummaryCard('Booked'),
                  ),
                  PlotSummaryCard(
                    title: 'On Hold',
                    count: _countByStatus('On Hold'),
                    color: const Color(0xFFD97706),
                    icon: Icons.pause_circle_outline_rounded,
                    isSelected: _activeStatusFilter == 'On Hold',
                    onTap: () => _filterBySummaryCard('On Hold'),
                  ),
                  PlotSummaryCard(
                    title: 'Registered',
                    count: _countByStatus('Registered'),
                    color: const Color(0xFF0284C7),
                    icon: Icons.verified_rounded,
                    isSelected: _activeStatusFilter == 'Registered',
                    onTap: () => _filterBySummaryCard('Registered'),
                  ),
                  PlotSummaryCard(
                    title: 'Cancelled',
                    count: _countByStatus('Cancelled'),
                    color: const Color(0xFFDC2626),
                    icon: Icons.cancel_outlined,
                    isSelected: _activeStatusFilter == 'Cancelled',
                    onTap: () => _filterBySummaryCard('Cancelled'),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),

          // Status Color Legend Row
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Wrap(
                spacing: 14,
                runSpacing: 8,
                alignment: WrapAlignment.spaceAround,
                children: [
                  _legendChip('Available', const Color(0xFF16A34A)),
                  _legendChip('Booked', const Color(0xFF781C1C)),
                  _legendChip('On Hold', const Color(0xFFD97706)),
                  _legendChip('Registered', const Color(0xFF0284C7)),
                  _legendChip('Cancelled', const Color(0xFFDC2626)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Responsive Interactive Plot Grid
          PlotInventoryGrid(
            plots: _filteredPlots,
          ),
          const SizedBox(height: 100), // Bottom padding to prevent floating nav bar overlap
        ],
      ),
    );
  }
}
