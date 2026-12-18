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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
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
          _headerCard(
            icon: Icons.grid_view_rounded,
            title: 'Plot Inventory Availability Matrix',
            subtitle: 'Real-time plot status grid & inventory lookup for Adi Shakti projects.',
            badge: '${_filteredPlots.length} Plots',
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
              final ratio = constraints.maxWidth > 800 ? 2.0 : (constraints.maxWidth > 500 ? 2.4 : 2.3);

              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: ratio,
                children: [
                  PlotSummaryCard(
                    title: 'Total Plots',
                    count: _countByStatus('All'),
                    color: const Color(0xFF5E4E4A),
                    icon: Icons.apps_rounded,
                    isSelected: _activeStatusFilter == 'All',
                    onTap: () => _filterBySummaryCard('All'),
                  ),
                  PlotSummaryCard(
                    title: 'Available',
                    count: _countByStatus('Available'),
                    color: const Color(0xFF2F7D52),
                    icon: Icons.check_circle_outline_rounded,
                    isSelected: _activeStatusFilter == 'Available',
                    onTap: () => _filterBySummaryCard('Available'),
                  ),
                  PlotSummaryCard(
                    title: 'Booked',
                    count: _countByStatus('Booked'),
                    color: const Color(0xFF6B0F1A),
                    icon: Icons.home_rounded,
                    isSelected: _activeStatusFilter == 'Booked',
                    onTap: () => _filterBySummaryCard('Booked'),
                  ),
                  PlotSummaryCard(
                    title: 'On Hold',
                    count: _countByStatus('On Hold'),
                    color: const Color(0xFFB7832F),
                    icon: Icons.pause_circle_outline_rounded,
                    isSelected: _activeStatusFilter == 'On Hold',
                    onTap: () => _filterBySummaryCard('On Hold'),
                  ),
                  PlotSummaryCard(
                    title: 'Registered',
                    count: _countByStatus('Registered'),
                    color: const Color(0xFF3F5E78),
                    icon: Icons.verified_rounded,
                    isSelected: _activeStatusFilter == 'Registered',
                    onTap: () => _filterBySummaryCard('Registered'),
                  ),
                  PlotSummaryCard(
                    title: 'Cancelled',
                    count: _countByStatus('Cancelled'),
                    color: const Color(0xFFB4232C),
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.goldSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _legendChip('Available', const Color(0xFF2F7D52)),
                _legendChip('Booked', const Color(0xFF6B0F1A)),
                _legendChip('On Hold', const Color(0xFFB7832F)),
                _legendChip('Registered', const Color(0xFF3F5E78)),
                _legendChip('Cancelled', const Color(0xFFB4232C)),
              ],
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
