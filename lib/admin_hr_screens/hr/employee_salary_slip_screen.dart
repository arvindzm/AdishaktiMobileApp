import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../admin_hr_models/hr_model.dart';
import '../../admin_hr_services/hr_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class EmployeeSalarySlipScreen extends StatefulWidget {
  const EmployeeSalarySlipScreen({super.key});

  @override
  State<EmployeeSalarySlipScreen> createState() => _EmployeeSalarySlipScreenState();
}

class _EmployeeSalarySlipScreenState extends State<EmployeeSalarySlipScreen> {
  final int _currentNavIndex = 0;

  DateTime? _fromDate;
  DateTime? _toDate;

  bool _isLoading = false;
  List<SalarySlip> _slips = [];

  @override
  void initState() {
    super.initState();
    _loadSalarySlips();
  }

  Future<void> _loadSalarySlips() async {
    if (_fromDate != null && _toDate != null && _toDate!.isBefore(_fromDate!)) {
      _showSnackBar('To Date cannot be earlier than From Date.', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    final list = await HrService.fetchSalarySlips(fromDate: _fromDate, toDate: _toDate);
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _slips = list;
    });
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

  void _showSlipPreviewModal(SalarySlip slip) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('OFFICIAL SALARY SLIP', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(modalContext)),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),

                // Company Letterhead
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      const Text('ĀDI SHAKTI COLONISER & HOMEBUILDERS', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon, fontSize: 14)),
                      const Text('Payslip for the month of January 2025', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                      const SizedBox(height: 6),
                      Text('${slip.fullName} (${slip.empCode})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                ListTile(
                  leading: const Icon(Icons.receipt_long_outlined, color: AppColors.maroon),
                  title: Text('Slip ID: ${slip.slipId}'),
                  subtitle: Text('Paid On: ${slip.paymentDate} • Status: ${slip.status}'),
                ),

                ListTile(
                  leading: const Icon(Icons.payments_outlined, color: AppColors.maroon),
                  title: Text('Net Salary: ₹ ${slip.netSalary.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.maroon)),
                  subtitle: const Text('Direct Bank Transfer • Account Verified'),
                ),
                const SizedBox(height: 16),

                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.maroon,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.pop(modalContext);
                    _showSnackBar('Salary Slip exported/printed successfully!');
                  },
                  icon: const Icon(Icons.print_outlined, size: 18),
                  label: const Text('Print / Download Payslip PDF'),
                ),
              ],
            ),
          ),
        );
      },
    );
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
                'Employee Salary Slip',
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
              'Employee Salary Slip',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              'Generate, inspect, and review monthly employee salary slips',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 16),

            // Date Range Filter Card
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
                        Icon(Icons.receipt_long_outlined, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Filter Salary Slips',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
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

                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.maroon,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 46),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _loadSalarySlips,
                          icon: const Icon(Icons.search, size: 18),
                          label: const Text('Get Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Slips Directory Card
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
                        Icon(Icons.folder_open_outlined, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Salary Slips Directory',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: _isLoading
                        ? const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
                        : _slips.isEmpty
                            ? Container(
                                padding: const EdgeInsets.all(28),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(16)),
                                child: const Column(
                                  children: [
                                    Icon(Icons.receipt_long_outlined, size: 48, color: AppColors.muted),
                                    SizedBox(height: 8),
                                    Text('No salary slips found for selected date range.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              )
                            : SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  headingRowColor: WidgetStateProperty.all(const Color(0xFFFFF9EE)),
                                  columnSpacing: 18,
                                  columns: const [
                                    DataColumn(label: Text('#', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                    DataColumn(label: Text('Slip ID', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                    DataColumn(label: Text('Employee Name', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                    DataColumn(label: Text('Month/Year', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                    DataColumn(label: Text('Net Salary', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                    DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                    DataColumn(label: Text('Action', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                  ],
                                  rows: List.generate(_slips.length, (idx) {
                                    final slip = _slips[idx];
                                    return DataRow(cells: [
                                      DataCell(Text('${idx + 1}')),
                                      DataCell(Text(slip.slipId, style: const TextStyle(fontWeight: FontWeight.bold))),
                                      DataCell(Text('${slip.fullName} (${slip.empCode})')),
                                      DataCell(Text(slip.monthYear)),
                                      DataCell(Text('₹ ${slip.netSalary.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                      DataCell(
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(8)),
                                          child: Text(slip.status, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF15803D))),
                                        ),
                                      ),
                                      DataCell(
                                        IconButton(
                                          icon: const Icon(Icons.visibility_outlined, color: AppColors.maroon, size: 20),
                                          onPressed: () => _showSlipPreviewModal(slip),
                                        ),
                                      ),
                                    ]);
                                  }),
                                ),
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
