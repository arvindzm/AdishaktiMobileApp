import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class PayoutFilterSection extends StatefulWidget {
  const PayoutFilterSection({
    super.key,
    required this.onSearch,
    required this.onReset,
    this.showPayoutNo = true,
    this.showExportPrint = false,
    this.onExportExcel,
    this.onPrint,
  });

  final Function({
    required String query,
    required DateTime? fromDate,
    required DateTime? toDate,
  }) onSearch;

  final VoidCallback onReset;
  final bool showPayoutNo;
  final bool showExportPrint;
  final VoidCallback? onExportExcel;
  final VoidCallback? onPrint;

  @override
  State<PayoutFilterSection> createState() => _PayoutFilterSectionState();
}

class _PayoutFilterSectionState extends State<PayoutFilterSection> {
  final _queryController = TextEditingController();
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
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

  void _triggerSearch() {
    widget.onSearch(
      query: _queryController.text.trim(),
      fromDate: _fromDate,
      toDate: _toDate,
    );
  }

  void _triggerReset() {
    setState(() {
      _queryController.clear();
      _fromDate = null;
      _toDate = null;
    });
    widget.onReset();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.filter_list_rounded, color: AppColors.maroon, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Filter Records & Statements',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.maroon),
                    ),
                  ],
                ),
                if (widget.showExportPrint)
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.table_view_outlined, color: Color(0xFF2F7D52)),
                        tooltip: 'Export Excel',
                        onPressed: widget.onExportExcel ??
                            () => ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Exporting report to Excel...')),
                                ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.print_outlined, color: AppColors.maroon),
                        tooltip: 'Print Statement',
                        onPressed: widget.onPrint ??
                            () => ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Preparing print preview...')),
                                ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                if (widget.showPayoutNo) ...[
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _queryController,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        hintText: 'Payout No / ID',
                        prefixIcon: const Icon(Icons.receipt_outlined, size: 18, color: AppColors.maroon),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],

                // From Date Picker
                Expanded(
                  flex: 3,
                  child: InkWell(
                    onTap: () => _pickDate(true),
                    borderRadius: BorderRadius.circular(10),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'From Date',
                        prefixIcon: const Icon(Icons.calendar_month_outlined, size: 16, color: AppColors.maroon),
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

                // To Date Picker
                Expanded(
                  flex: 3,
                  child: InkWell(
                    onTap: () => _pickDate(false),
                    borderRadius: BorderRadius.circular(10),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'To Date',
                        prefixIcon: const Icon(Icons.calendar_month_outlined, size: 16, color: AppColors.maroon),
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
            const SizedBox(height: 14),

            // Action Buttons Row
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.maroon,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _triggerSearch,
                    icon: const Icon(Icons.search_rounded, size: 18),
                    label: const Text('Get Details', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.4)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
