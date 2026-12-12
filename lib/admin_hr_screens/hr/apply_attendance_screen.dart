import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../admin_hr_models/hr_model.dart';
import '../../admin_hr_services/hr_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class ApplyAttendanceScreen extends StatefulWidget {
  const ApplyAttendanceScreen({super.key});

  @override
  State<ApplyAttendanceScreen> createState() => _ApplyAttendanceScreenState();
}

class _ApplyAttendanceScreenState extends State<ApplyAttendanceScreen> {
  final int _currentNavIndex = 0;

  DateTime _attendanceDate = DateTime.now();
  bool _isLoading = false;
  bool _isSaving = false;

  List<AttendanceItem> _attendanceList = [];

  @override
  void initState() {
    super.initState();
    _loadEmployeeList();
  }

  Future<void> _loadEmployeeList() async {
    setState(() => _isLoading = true);
    final employees = await HrService.fetchEmployees();
    final dateStr = '${_attendanceDate.day}/${_attendanceDate.month}/${_attendanceDate.year}';

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _attendanceList = employees.map((emp) {
        return AttendanceItem(
          empCode: emp.empCode,
          fullName: emp.fullName,
          department: emp.department,
          date: dateStr,
          status: 'Present',
        );
      }).toList();
    });
  }

  void _markAll(String status) {
    setState(() {
      for (final item in _attendanceList) {
        item.status = status;
      }
    });
    _showSnackBar('All employees marked as $status');
  }

  Future<void> _saveAttendance() async {
    if (_attendanceList.isEmpty) return;

    setState(() => _isSaving = true);
    final dateStr = '${_attendanceDate.day}/${_attendanceDate.month}/${_attendanceDate.year}';

    for (final item in _attendanceList) {
      item.date = dateStr;
    }

    final success = await HrService.saveAttendance(_attendanceList);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      _showSnackBar('Employee Attendance for $dateStr saved successfully!');
    } else {
      _showSnackBar('Failed to save attendance. Please try again.', isError: true);
    }
  }

  Future<void> _pickAttendanceDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _attendanceDate,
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
      setState(() => _attendanceDate = picked);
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
                'Apply Attendance',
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
              'Employee Attendance',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              'Mark and record daily employee attendance status',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 16),

            // Date & Quick Action Control Card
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
                        Icon(Icons.how_to_reg_outlined, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Attendance Date & Control',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        InkWell(
                          onTap: _pickAttendanceDate,
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Attendance Date *',
                              prefixIcon: Icon(Icons.calendar_today_outlined, color: AppColors.maroon),
                            ),
                            child: Text('${_attendanceDate.day}/${_attendanceDate.month}/${_attendanceDate.year}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          ),
                        ),
                        const SizedBox(height: 14),

                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 42),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                onPressed: () => _markAll('Present'),
                                icon: const Icon(Icons.check_circle_outline, color: Colors.green, size: 18),
                                label: const Text('Mark All Present'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 42),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                onPressed: () => _markAll('Absent'),
                                icon: const Icon(Icons.cancel_outlined, color: Colors.red, size: 18),
                                label: const Text('Mark All Absent'),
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

            // Employee Attendance Table Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Employee Attendance List', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                    const SizedBox(height: 12),

                    if (_isLoading)
                      const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
                    else ...[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(const Color(0xFFFFF9EE)),
                          columnSpacing: 16,
                          columns: const [
                            DataColumn(label: Text('#', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                            DataColumn(label: Text('Emp Code', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                            DataColumn(label: Text('Employee Name', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                            DataColumn(label: Text('Department', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                            DataColumn(label: Text('Attendance Status', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                          ],
                          rows: List.generate(_attendanceList.length, (idx) {
                            final item = _attendanceList[idx];
                            return DataRow(cells: [
                              DataCell(Text('${idx + 1}')),
                              DataCell(Text(item.empCode, style: const TextStyle(fontWeight: FontWeight.bold))),
                              DataCell(Text(item.fullName, style: const TextStyle(fontWeight: FontWeight.bold))),
                              DataCell(Text(item.department)),
                              DataCell(
                                Row(
                                  children: ['Present', 'Absent', 'Half Day', 'Leave'].map((st) {
                                    final isSelected = item.status == st;
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 4),
                                      child: ChoiceChip(
                                        label: Text(st, style: TextStyle(fontSize: 10, color: isSelected ? Colors.white : AppColors.text, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                                        selected: isSelected,
                                        selectedColor: st == 'Present'
                                            ? Colors.green
                                            : st == 'Absent'
                                                ? Colors.red
                                                : st == 'Half Day'
                                                    ? Colors.orange
                                                    : AppColors.maroon,
                                        onSelected: (selected) {
                                          if (selected) setState(() => item.status = st);
                                        },
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ]);
                          }),
                        ),
                      ),
                      const SizedBox(height: 20),

                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.maroon,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _isSaving ? null : _saveAttendance,
                        icon: _isSaving
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Icon(Icons.check_circle_rounded, size: 20),
                        label: Text(
                          _isSaving ? 'Saving Attendance...' : 'Save Attendance Record',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                    ],
                  ],
                ),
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
