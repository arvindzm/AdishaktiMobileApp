import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/customer_reports_model.dart';
import '../services/customer_reports_service.dart';

class CustomerPlotAvailabilityScreen extends StatefulWidget {
  const CustomerPlotAvailabilityScreen({super.key});

  @override
  State<CustomerPlotAvailabilityScreen> createState() => _CustomerPlotAvailabilityScreenState();
}

class _CustomerPlotAvailabilityScreenState extends State<CustomerPlotAvailabilityScreen> {
  List<CustomerPlotRecord> _plotRecords = [];
  bool _isLoading = true;

  String _selectedSite = 'Royal Palm City Phase 1';
  String _selectedSector = 'All Sectors';
  String _selectedBlock = 'All Blocks';
  String _selectedStatus = 'All Statuses';

  final _plotNoController = TextEditingController();

  final List<String> _sites = const ['All Sites', 'Royal Palm City Phase 1', 'Green Paradise Estate', 'Sunrise City Enclave'];
  final List<String> _sectors = const ['All Sectors', 'Sector A', 'Sector B', 'Sector C'];
  final List<String> _blocks = const ['All Blocks', 'Block 1', 'Block 2', 'Block 3'];
  final List<String> _statuses = const ['All Statuses', 'Available', 'On Hold', 'Booked', 'Allotted'];

  @override
  void initState() {
    super.initState();
    _loadPlotAvailability();
  }

  @override
  void dispose() {
    _plotNoController.dispose();
    super.dispose();
  }

  void _loadPlotAvailability() async {
    setState(() => _isLoading = true);
    final plots = await CustomerReportsService.fetchPlotAvailability(
      site: _selectedSite,
      sector: _selectedSector,
      block: _selectedBlock,
      plotNo: _plotNoController.text,
      status: _selectedStatus,
    );

    if (!mounted) return;
    setState(() {
      _plotRecords = plots;
      _isLoading = false;
    });
  }

  void _resetFilters() {
    setState(() {
      _selectedSite = 'Royal Palm City Phase 1';
      _selectedSector = 'All Sectors';
      _selectedBlock = 'All Blocks';
      _selectedStatus = 'All Statuses';
      _plotNoController.clear();
    });
    _loadPlotAvailability();
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'available':
        return const Color(0xFF16A34A); // Green
      case 'on hold':
        return const Color(0xFFD97706); // Yellow/Gold
      case 'booked':
        return const Color(0xFF781C1C); // Red/Maroon
      case 'allotted':
        return const Color(0xFF7C3AED); // Purple
      default:
        return AppColors.muted;
    }
  }

  void _showPlotDetailsDialog(CustomerPlotRecord plot) {
    final color = _getStatusColor(plot.status);

    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.home_work_rounded, color: color, size: 22),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  plot.plotNo,
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon),
                                ),
                                Text(
                                  '${plot.siteName} • ${plot.sector}',
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        plot.status,
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 10),

                _detailRow('Site Location', plot.siteName),
                _detailRow('Sector & Block', '${plot.sector}, ${plot.block}'),
                _detailRow('Plot Dimensions', plot.areaSqFt),
                _detailRow('Facing Direction', plot.facing),
                _detailRow('Rate per Sq.Ft.', plot.ratePerSqFt),
                _detailRow('Total Plot Price', plot.totalAmount, isBold: true, color: AppColors.maroon),

                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Close Details'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                fontSize: 13,
                color: color ?? AppColors.text,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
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
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.text),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Filter Section Card
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.grid_view_outlined, color: AppColors.maroon, size: 22),
                      SizedBox(width: 8),
                      Text(
                        'Plot Availability Inventory Filters',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.maroon),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 16),

                  // Row 1: Site, Sector, Block
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isDesktop = constraints.maxWidth > 750;
                      return isDesktop
                          ? Row(
                              children: [
                                Expanded(child: _buildDropdown('Select Site (Required)', _selectedSite, _sites, (val) => setState(() => _selectedSite = val!))),
                                const SizedBox(width: 10),
                                Expanded(child: _buildDropdown('Select Sector', _selectedSector, _sectors, (val) => setState(() => _selectedSector = val!))),
                                const SizedBox(width: 10),
                                Expanded(child: _buildDropdown('Select Block', _selectedBlock, _blocks, (val) => setState(() => _selectedBlock = val!))),
                              ],
                            )
                          : Column(
                              children: [
                                _buildDropdown('Select Site (Required)', _selectedSite, _sites, (val) => setState(() => _selectedSite = val!)),
                                const SizedBox(height: 12),
                                _buildDropdown('Select Sector', _selectedSector, _sectors, (val) => setState(() => _selectedSector = val!)),
                                const SizedBox(height: 12),
                                _buildDropdown('Select Block', _selectedBlock, _blocks, (val) => setState(() => _selectedBlock = val!)),
                              ],
                            );
                    },
                  ),
                  const SizedBox(height: 14),

                  // Row 2: Plot No & Plot Status
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isDesktop = constraints.maxWidth > 750;
                      return isDesktop
                          ? Row(
                              children: [
                                Expanded(child: _buildTextField('Plot No.', _plotNoController, Icons.numbers_outlined)),
                                const SizedBox(width: 10),
                                Expanded(child: _buildDropdown('Plot Status', _selectedStatus, _statuses, (val) => setState(() => _selectedStatus = val!))),
                                const SizedBox(width: 10),
                                const Spacer(),
                              ],
                            )
                          : Column(
                              children: [
                                _buildTextField('Plot No.', _plotNoController, Icons.numbers_outlined),
                                const SizedBox(height: 12),
                                _buildDropdown('Plot Status', _selectedStatus, _statuses, (val) => setState(() => _selectedStatus = val!)),
                              ],
                            );
                    },
                  ),
                  const SizedBox(height: 18),

                  // Buttons Row
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.maroon,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          onPressed: _loadPlotAvailability,
                          icon: const Icon(Icons.search_rounded, size: 18),
                          label: const Text('Search Availability', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.4)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                        ),
                        onPressed: _resetFilters,
                        icon: const Icon(Icons.refresh_rounded, size: 18, color: AppColors.maroon),
                        label: const Text('Reset', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Status Legend Card
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Wrap(
                spacing: 16,
                runSpacing: 8,
                alignment: WrapAlignment.spaceAround,
                children: [
                  _legendChip('Green – Available', const Color(0xFF16A34A)),
                  _legendChip('Yellow – On Hold', const Color(0xFFD97706)),
                  _legendChip('Red – Booked', const Color(0xFF781C1C)),
                  _legendChip('Purple – Allotted', const Color(0xFF7C3AED)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Plot Availability Matrix / Grid Display
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: AppColors.maroon),
              ),
            )
          else if (_plotRecords.isEmpty)
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              child: Padding(
                padding: const EdgeInsets.all(36),
                child: Column(
                  children: [
                    Icon(Icons.grid_off_rounded, size: 54, color: AppColors.maroon.withValues(alpha: 0.4)),
                    const SizedBox(height: 12),
                    const Text(
                      'No Plot Availability Found',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.maroon),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'No plots match the selected site, sector, block or status options.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth > 900 ? 5 : (constraints.maxWidth > 600 ? 4 : 3);

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: constraints.maxWidth > 600 ? 1.25 : 1.05,
                  ),
                  itemCount: _plotRecords.length,
                  itemBuilder: (context, index) {
                    final p = _plotRecords[index];
                    final color = _getStatusColor(p.status);

                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _showPlotDetailsDialog(p),
                        borderRadius: BorderRadius.circular(14),
                        child: Ink(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: color, width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: color.withValues(alpha: 0.15),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.home_work_rounded, size: 10, color: Colors.white),
                                  ),
                                  Flexible(
                                    child: Text(
                                      p.block,
                                      style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: color),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      p.plotNo,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w900,
                                        color: color,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    p.areaSqFt,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  p.status,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildDropdown(String label, String value, List<String> items, ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.text)),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          initialValue: value,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          items: items.map((i) => DropdownMenuItem(value: i, child: Text(i, style: const TextStyle(fontSize: 12.5)))).toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.text)),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: 'Enter $label',
            prefixIcon: Icon(icon, size: 16, color: AppColors.maroon),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }
}
