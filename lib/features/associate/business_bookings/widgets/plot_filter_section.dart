import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class PlotFilterSection extends StatefulWidget {
  const PlotFilterSection({
    super.key,
    required this.onFilterApplied,
    required this.onReset,
  });

  final Function({
    required String site,
    required String sector,
    required String block,
    required String status,
  }) onFilterApplied;

  final VoidCallback onReset;

  @override
  State<PlotFilterSection> createState() => _PlotFilterSectionState();
}

class _PlotFilterSectionState extends State<PlotFilterSection> {
  String _selectedSite = 'All Sites';
  String _selectedSector = 'All Sectors';
  String _selectedBlock = 'All Blocks';
  String _selectedStatus = 'All Statuses';

  final List<String> _sites = const ['All Sites', 'Royal Palm City', 'Green Paradise Estate', 'Sunrise Enclave'];
  final List<String> _sectors = const ['All Sectors', 'Sector A', 'Sector B', 'Sector C'];
  final List<String> _blocks = const ['All Blocks', 'Block 1', 'Block 2', 'Block 3'];
  final List<String> _statuses = const ['All Statuses', 'Available', 'Booked', 'On Hold', 'Registered', 'Cancelled'];

  void _applyFilter() {
    widget.onFilterApplied(
      site: _selectedSite,
      sector: _selectedSector,
      block: _selectedBlock,
      status: _selectedStatus,
    );
  }

  void _resetFilter() {
    setState(() {
      _selectedSite = 'All Sites';
      _selectedSector = 'All Sectors';
      _selectedBlock = 'All Blocks';
      _selectedStatus = 'All Statuses';
    });
    widget.onReset();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
        boxShadow: [BoxShadow(color: AppColors.maroon.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 5))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.goldSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
                  ),
                  child: const Icon(Icons.tune_rounded, color: AppColors.maroon, size: 18),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Plot Matrix Inventory Filters',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Dropdowns Row 1
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedSite,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.text, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      labelText: 'Site Location',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    items: _sites.map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: (val) => setState(() => _selectedSite = val ?? _sites.first),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedSector,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.text, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      labelText: 'Sector',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    items: _sectors.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                    onChanged: (val) => setState(() => _selectedSector = val ?? _sectors.first),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Dropdowns Row 2
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedBlock,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.text, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      labelText: 'Block',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    items: _blocks.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                    onChanged: (val) => setState(() => _selectedBlock = val ?? _blocks.first),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedStatus,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.text, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      labelText: 'Plot Status',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    items: _statuses.map((st) => DropdownMenuItem(value: st, child: Text(st))).toList(),
                    onChanged: (val) => setState(() => _selectedStatus = val ?? _statuses.first),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.maroon,
                      foregroundColor: Colors.white,
                      elevation: 3,
                      shadowColor: AppColors.maroon.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    onPressed: _applyFilter,
                    icon: const Icon(Icons.grid_view_rounded, size: 18),
                    label: const Text('Show Availability', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.goldSoft,
                    side: BorderSide(color: AppColors.gold.withValues(alpha: 0.6)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  onPressed: _resetFilter,
                  icon: const Icon(Icons.refresh_rounded, size: 18, color: AppColors.maroon),
                  label: const Text('Reset', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
