import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../admin_hr_models/hr_model.dart';
import '../../admin_hr_services/hr_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class AttendanceReportScreen extends StatefulWidget {
  const AttendanceReportScreen({super.key});

  @override
  State<AttendanceReportScreen> createState() => _AttendanceReportScreenState();
}

class _AttendanceReportScreenState extends State<AttendanceReportScreen> {
  final int _currentNavIndex = 0;

  final _searchQueryCtrl = TextEditingController();
  final _quickFilterCtrl = TextEditingController();

  DateTime? _fromDate;
  DateTime? _toDate;

  bool _isLoading = false;
  List<AttendanceItem> _attendanceList = [];

  int _currentPage = 1;
  final int _pageSize = 5;

  @override
  void initState() {
    super.initState();
    _loadAttendanceReport();
  }

  @override
  void dispose() {
    _searchQueryCtrl.dispose();
    _quickFilterCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAttendanceReport() async {
    if (_fromDate != null && _toDate != null && _toDate!.isBefore(_fromDate!)) {
      _showSnackBar('To Date cannot be earlier than From Date.', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    final list = await HrService.fetchAttendanceReport(
      query: _searchQueryCtrl.text.trim(),
      fromDate: _fromDate,
      toDate: _toDate,
    );

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _attendanceList = list;
      _currentPage = 1;
    });
  }

  void _resetFilters() {
    setState(() {
      _searchQueryCtrl.clear();
      _quickFilterCtrl.clear();
      _fromDate = null;
      _toDate = null;
    });
    _loadAttendanceReport();
  }

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.maroon),
          ),
          child: child!,
        );
      },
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

  void _showSnackBar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : AppColors.maroon,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _quickFilterCtrl.text.toLowerCase();
    final filtered = _attendanceList.where((a) =>
      a.fullName.toLowerCase().contains(query) ||
      a.empCode.toLowerCase().contains(query) ||
      a.department.toLowerCase().contains(query) ||
      a.status.toLowerCase().contains(query)
    ).toList();

    final totalItems = filtered.length;
    final totalPages = (totalItems / _pageSize).ceil();
    final startIndex = (_currentPage - 1) * _pageSize;
    final endIndex = (startIndex + _pageSize < totalItems) ? startIndex + _pageSize : totalItems;
    final paginatedItems = totalItems > 0 ? filtered.sublist(startIndex, endIndex) : <AttendanceItem>[];

    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: Builder(
          builder: (builderContext) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.text, size: 28),
            onPressed: () => Scaffold.of(builderContext).openDrawer(),
          ),
        ),
        title: Row(
          children: [
            Image.asset(
              AppAssets.logo,
              height: 40,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.home_work_rounded,
                color: AppColors.maroon,
                size: 28,
              ),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Attendance Report',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26),
            onPressed: () => context.go('/notifications'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            // Page Heading
            const Text(
              'Attendance Report',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              'Search and inspect attendance records across date ranges and departments',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 16),

            // Search Filters Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(
                      color: AppColors.maroon,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.event_note_outlined, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Filter Attendance History',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _searchQueryCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Username / Employee Code',
                            hintText: 'e.g. EMP-1001 / Rajesh',
                            prefixIcon: Icon(Icons.badge_outlined, color: AppColors.maroon),
                          ),
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => _pickDate(true),
                                child: InputDecorator(
                                  decoration: const InputDecoration(labelText: 'From Date', prefixIcon: Icon(Icons.calendar_today_outlined, color: AppColors.maroon)),
                                  child: Text(_fromDate != null ? '${_fromDate!.day}/${_fromDate!.month}/${_fromDate!.year}' : 'Select Date', style: TextStyle(color: _fromDate != null ? AppColors.text : AppColors.muted)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: InkWell(
                                onTap: () => _pickDate(false),
                                child: InputDecorator(
                                  decoration: const InputDecoration(labelText: 'To Date', prefixIcon: Icon(Icons.calendar_month_outlined, color: AppColors.maroon)),
                                  child: Text(_toDate != null ? '${_toDate!.day}/${_toDate!.month}/${_toDate!.year}' : 'Select Date', style: TextStyle(color: _toDate != null ? AppColors.text : AppColors.muted)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 46),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: _resetFilters,
                                child: const Text('Reset Filters', style: TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.maroon,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 46),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: _loadAttendanceReport,
                                icon: const Icon(Icons.search, size: 18),
                                label: const Text('Get Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Attendance Data Table Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.list_alt_outlined, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Attendance History Directory',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _quickFilterCtrl,
                          onChanged: (_) => setState(() => _currentPage = 1),
                          decoration: InputDecoration(
                            hintText: 'Search report by name, ID, status...',
                            prefixIcon: const Icon(Icons.search_rounded, color: AppColors.maroon),
                            suffixIcon: _quickFilterCtrl.text.isNotEmpty
                                ? IconButton(icon: const Icon(Icons.clear, size: 18), onPressed: () => setState(() => _quickFilterCtrl.clear()))
                                : null,
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                          ),
                        ),
                        const SizedBox(height: 14),

                        if (_isLoading)
                          const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
                        else if (paginatedItems.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(28),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(16)),
                            child: const Column(
                              children: [
                                Icon(Icons.event_busy_outlined, size: 48, color: AppColors.muted),
                                SizedBox(height: 8),
                                Text('No attendance records match your search criteria.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          )
                        else ...[
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              headingRowColor: WidgetStateProperty.all(const Color(0xFFFFF9EE)),
                              columnSpacing: 18,
                              columns: const [
                                DataColumn(label: Text('#', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Emp Code', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Employee Name', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Department', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Date', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Check-In', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Check-Out', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                              ],
                              rows: List.generate(paginatedItems.length, (idx) {
                                final item = paginatedItems[idx];
                                final statusColor = item.status == 'Present'
                                    ? const Color(0xFF15803D)
                                    : item.status == 'Absent'
                                        ? const Color(0xFFB91C1C)
                                        : item.status == 'Half Day'
                                            ? Colors.orange.shade800
                                            : AppColors.maroon;
                                final statusBg = item.status == 'Present'
                                    ? const Color(0xFFDCFCE7)
                                    : item.status == 'Absent'
                                        ? const Color(0xFFFEE2E2)
                                        : const Color(0xFFFFF3DC);

                                return DataRow(cells: [
                                  DataCell(Text('${startIndex + idx + 1}')),
                                  DataCell(Text(item.empCode, style: const TextStyle(fontWeight: FontWeight.bold))),
                                  DataCell(Text(item.fullName, style: const TextStyle(fontWeight: FontWeight.bold))),
                                  DataCell(Text(item.department)),
                                  DataCell(Text(item.date)),
                                  DataCell(
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(8)),
                                      child: Text(item.status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor)),
                                    ),
                                  ),
                                  DataCell(Text(item.checkInTime)),
                                  DataCell(Text(item.checkOutTime)),
                                ]);
                              }),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Pagination
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Showing ${startIndex + 1}-$endIndex of $totalItems', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.chevron_left_rounded),
                                    onPressed: _currentPage > 1 ? () => setState(() => _currentPage--) : null,
                                  ),
                                  Text('Page $_currentPage of ${totalPages == 0 ? 1 : totalPages}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                  IconButton(
                                    icon: const Icon(Icons.chevron_right_rounded),
                                    onPressed: _currentPage < totalPages ? () => setState(() => _currentPage++) : null,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}
