import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class BookingFilterSection extends StatefulWidget {
  const BookingFilterSection({
    super.key,
    required this.onSearch,
    required this.onReset,
  });

  final Function({
    required String customerId,
    required String bookingNo,
    required String site,
    required String sector,
    required String block,
    required String plotNo,
    required DateTime? fromDate,
    required DateTime? toDate,
  }) onSearch;

  final VoidCallback onReset;

  @override
  State<BookingFilterSection> createState() => _BookingFilterSectionState();
}

class _BookingFilterSectionState extends State<BookingFilterSection> {
  final _custIdController = TextEditingController();
  final _bookingNoController = TextEditingController();
  final _plotNoController = TextEditingController();

  String _selectedSite = 'All Sites';
  String _selectedSector = 'All Sectors';
  String _selectedBlock = 'All Blocks';

  DateTime? _fromDate;
  DateTime? _toDate;

  bool _isExpanded = false;

  final List<String> _sites = const ['All Sites', 'Royal Palm City', 'Green Paradise Estate', 'Sunrise Enclave'];
  final List<String> _sectors = const ['All Sectors', 'Sector A', 'Sector B', 'Sector C'];
  final List<String> _blocks = const ['All Blocks', 'Block 1', 'Block 2', 'Block 3'];

  @override
  void dispose() {
    _custIdController.dispose();
    _bookingNoController.dispose();
    _plotNoController.dispose();
    super.dispose();
  }

  void _triggerSearch() {
    widget.onSearch(
      customerId: _custIdController.text.trim(),
      bookingNo: _bookingNoController.text.trim(),
      site: _selectedSite,
      sector: _selectedSector,
      block: _selectedBlock,
      plotNo: _plotNoController.text.trim(),
      fromDate: _fromDate,
      toDate: _toDate,
    );
  }

  void _triggerReset() {
    setState(() {
      _custIdController.clear();
      _bookingNoController.clear();
      _plotNoController.clear();
      _selectedSite = 'All Sites';
      _selectedSector = 'All Sectors';
      _selectedBlock = 'All Blocks';
      _fromDate = null;
      _toDate = null;
    });
    widget.onReset();
  }

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.maroon,
            onPrimary: Colors.white,
            onSurface: AppColors.text,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Select Date';
    return "${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}";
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.goldSoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
                        ),
                        child: const Icon(Icons.filter_alt_outlined, color: AppColors.maroon, size: 18),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Search & Filter Bookings',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.maroon,
                    backgroundColor: _isExpanded ? AppColors.goldSoft : Colors.transparent,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => setState(() => _isExpanded = !_isExpanded),
                  icon: Icon(_isExpanded ? Icons.keyboard_arrow_up : Icons.tune_rounded, size: 18),
                  label: Text(_isExpanded ? 'Collapse' : 'Advanced Filters'),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Quick Search Inputs Row
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _bookingNoController,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: 'Booking No (e.g. BK-2025)',
                      hintStyle: const TextStyle(fontSize: 12, color: AppColors.muted),
                      prefixIcon: const Icon(Icons.bookmark_outline, size: 18, color: AppColors.maroon),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _custIdController,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: 'Customer ID / Name',
                      hintStyle: const TextStyle(fontSize: 12, color: AppColors.muted),
                      prefixIcon: const Icon(Icons.person_outline, size: 18, color: AppColors.maroon),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),

            // Collapsible Advanced Filters
            if (_isExpanded) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedSite,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.text, fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        labelText: 'Site',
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
                    child: TextField(
                      controller: _plotNoController,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        labelText: 'Plot Number',
                        hintText: 'e.g. Plot #42',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Date Pickers Row
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickDate(true),
                      borderRadius: BorderRadius.circular(10),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'From Date',
                          prefixIcon: const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.maroon),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          _formatDate(_fromDate),
                          style: TextStyle(fontSize: 12, color: _fromDate != null ? AppColors.text : AppColors.muted),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickDate(false),
                      borderRadius: BorderRadius.circular(10),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'To Date',
                          prefixIcon: const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.maroon),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          _formatDate(_toDate),
                          style: TextStyle(fontSize: 12, color: _toDate != null ? AppColors.text : AppColors.muted),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 14),

            // Action Buttons Row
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
                    onPressed: _triggerSearch,
                    icon: const Icon(Icons.search_rounded, size: 18),
                    label: const Text('Search Bookings', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.goldSoft,
                    side: BorderSide(color: AppColors.gold.withValues(alpha: 0.6)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onPressed: _triggerReset,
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
