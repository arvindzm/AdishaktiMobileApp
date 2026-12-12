import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/customer_reports_model.dart';
import '../services/customer_reports_service.dart';

class CustomerBookingDetailsScreen extends StatefulWidget {
  const CustomerBookingDetailsScreen({super.key});

  @override
  State<CustomerBookingDetailsScreen> createState() => _CustomerBookingDetailsScreenState();
}

class _CustomerBookingDetailsScreenState extends State<CustomerBookingDetailsScreen> {
  List<CustomerBookingDetailRecord> _bookingRecords = [];
  bool _isLoading = true;

  // Search Filter Controllers & State
  String _selectedSite = 'All Sites';
  String _selectedSector = 'All Sectors';
  String _selectedBlock = 'All Blocks';

  final _plotNoController = TextEditingController();
  final _associateIdController = TextEditingController();
  final _customerIdController = TextEditingController();
  final _bookingNoController = TextEditingController();

  DateTime? _fromDate;
  DateTime? _toDate;

  final List<String> _sites = const ['All Sites', 'Royal Palm City Phase 1', 'Green Paradise Estate', 'Sunrise City Enclave'];
  final List<String> _sectors = const ['All Sectors', 'Sector A', 'Sector B', 'Sector C'];
  final List<String> _blocks = const ['All Blocks', 'Block 1', 'Block 2', 'Block 3'];

  @override
  void initState() {
    super.initState();
    _loadBookingRecords();
  }

  @override
  void dispose() {
    _plotNoController.dispose();
    _associateIdController.dispose();
    _customerIdController.dispose();
    _bookingNoController.dispose();
    super.dispose();
  }

  void _loadBookingRecords() async {
    setState(() => _isLoading = true);
    final records = await CustomerReportsService.fetchBookingDetails(
      site: _selectedSite,
      sector: _selectedSector,
      block: _selectedBlock,
      plotNo: _plotNoController.text,
      associateId: _associateIdController.text,
      customerId: _customerIdController.text,
      bookingNo: _bookingNoController.text,
      fromDate: _fromDate,
      toDate: _toDate,
    );

    if (!mounted) return;
    setState(() {
      _bookingRecords = records;
      _isLoading = false;
    });
  }

  void _resetFilters() {
    setState(() {
      _selectedSite = 'All Sites';
      _selectedSector = 'All Sectors';
      _selectedBlock = 'All Blocks';
      _plotNoController.clear();
      _associateIdController.clear();
      _customerIdController.clear();
      _bookingNoController.clear();
      _fromDate = null;
      _toDate = null;
    });
    _loadBookingRecords();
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
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search Criteria Card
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
                      Icon(Icons.manage_search_outlined, color: AppColors.maroon, size: 22),
                      SizedBox(width: 8),
                      Text(
                        'Search Booking Criteria',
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
                                Expanded(child: _buildDropdown('Select Site', _selectedSite, _sites, (val) => setState(() => _selectedSite = val!))),
                                const SizedBox(width: 10),
                                Expanded(child: _buildDropdown('Select Sector', _selectedSector, _sectors, (val) => setState(() => _selectedSector = val!))),
                                const SizedBox(width: 10),
                                Expanded(child: _buildDropdown('Select Block', _selectedBlock, _blocks, (val) => setState(() => _selectedBlock = val!))),
                              ],
                            )
                          : Column(
                              children: [
                                _buildDropdown('Select Site', _selectedSite, _sites, (val) => setState(() => _selectedSite = val!)),
                                const SizedBox(height: 12),
                                _buildDropdown('Select Sector', _selectedSector, _sectors, (val) => setState(() => _selectedSector = val!)),
                                const SizedBox(height: 12),
                                _buildDropdown('Select Block', _selectedBlock, _blocks, (val) => setState(() => _selectedBlock = val!)),
                              ],
                            );
                    },
                  ),
                  const SizedBox(height: 14),

                  // Row 2: Plot No, Associate ID, Customer ID
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isDesktop = constraints.maxWidth > 750;
                      return isDesktop
                          ? Row(
                              children: [
                                Expanded(child: _buildTextField('Plot Number', _plotNoController, Icons.grid_view_rounded)),
                                const SizedBox(width: 10),
                                Expanded(child: _buildTextField('Associate ID', _associateIdController, Icons.badge_outlined)),
                                const SizedBox(width: 10),
                                Expanded(child: _buildTextField('Customer ID', _customerIdController, Icons.person_outline)),
                              ],
                            )
                          : Column(
                              children: [
                                _buildTextField('Plot Number', _plotNoController, Icons.grid_view_rounded),
                                const SizedBox(height: 12),
                                _buildTextField('Associate ID', _associateIdController, Icons.badge_outlined),
                                const SizedBox(height: 12),
                                _buildTextField('Customer ID', _customerIdController, Icons.person_outline),
                              ],
                            );
                    },
                  ),
                  const SizedBox(height: 14),

                  // Row 3: Booking No, From Date, To Date
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isDesktop = constraints.maxWidth > 750;
                      return isDesktop
                          ? Row(
                              children: [
                                Expanded(child: _buildTextField('Booking No.', _bookingNoController, Icons.receipt_long_outlined)),
                                const SizedBox(width: 10),
                                Expanded(child: _buildDatePickerTile('From Date', _fromDate, true)),
                                const SizedBox(width: 10),
                                Expanded(child: _buildDatePickerTile('To Date', _toDate, false)),
                              ],
                            )
                          : Column(
                              children: [
                                _buildTextField('Booking No.', _bookingNoController, Icons.receipt_long_outlined),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(child: _buildDatePickerTile('From Date', _fromDate, true)),
                                    const SizedBox(width: 10),
                                    Expanded(child: _buildDatePickerTile('To Date', _toDate, false)),
                                  ],
                                ),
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
                          onPressed: _loadBookingRecords,
                          icon: const Icon(Icons.search_rounded, size: 18),
                          label: const Text('Search Report', style: TextStyle(fontWeight: FontWeight.bold)),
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

          // Report Table Header & List
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: AppColors.maroon),
              ),
            )
          else if (_bookingRecords.isEmpty)
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              child: Padding(
                padding: const EdgeInsets.all(36),
                child: Column(
                  children: [
                    Icon(Icons.assignment_late_outlined, size: 54, color: AppColors.maroon.withValues(alpha: 0.4)),
                    const SizedBox(height: 12),
                    const Text(
                      'No Booking Details Records Found',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.maroon),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'No customer plot bookings match the entered search filter criteria.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          else
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(const Color(0xFF3A0A10)),
                    headingTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                    dataTextStyle: const TextStyle(fontSize: 12.5, color: AppColors.text, fontWeight: FontWeight.w600),
                    columnSpacing: 18,
                    columns: const [
                      DataColumn(label: Text('#', style: TextStyle(color: Color(0xFFC9A24A)))),
                      DataColumn(label: Text('Customer Info')),
                      DataColumn(label: Text('Associate Info')),
                      DataColumn(label: Text('Plot Info')),
                      DataColumn(label: Text('Booking No.', style: TextStyle(color: Color(0xFFC9A24A)))),
                      DataColumn(label: Text('Booking Amount')),
                      DataColumn(label: Text('Paid Amount')),
                      DataColumn(label: Text('Plan')),
                      DataColumn(label: Text('Total EMI')),
                      DataColumn(label: Text('Due Amount')),
                      DataColumn(label: Text('Action', style: TextStyle(color: Color(0xFFC9A24A)))),
                    ],
                    rows: _bookingRecords.map((r) {
                      return DataRow(
                        cells: [
                          DataCell(Text('${r.srNo}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(r.customerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text('ID: ${r.customerId}', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                              ],
                            ),
                          ),
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(r.associateName),
                                Text('ID: ${r.associateId}', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                              ],
                            ),
                          ),
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(r.plotInfo, style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(r.siteName, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                              ],
                            ),
                          ),
                          DataCell(Text(r.bookingNo, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                          DataCell(Text(r.bookingAmount, style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataCell(Text(r.paidAmount, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2F7D52)))),
                          DataCell(Text(r.plan)),
                          DataCell(Text(r.totalEmi)),
                          DataCell(Text(r.dueAmount, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFB4232C)))),
                          DataCell(
                            IconButton(
                              icon: const Icon(Icons.download_rounded, color: AppColors.maroon, size: 20),
                              tooltip: 'Download Statement',
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Downloading Booking Statement for ${r.bookingNo}...')),
                                );
                              },
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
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

  Widget _buildDatePickerTile(String label, DateTime? selectedDate, bool isFrom) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.text)),
        const SizedBox(height: 4),
        InkWell(
          onTap: () => _pickDate(isFrom),
          borderRadius: BorderRadius.circular(10),
          child: InputDecorator(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.calendar_month_outlined, size: 16, color: AppColors.maroon),
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              _formatDate(selectedDate),
              style: TextStyle(fontSize: 12, color: selectedDate != null ? AppColors.text : AppColors.muted),
            ),
          ),
        ),
      ],
    );
  }
}
