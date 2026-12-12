import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../admin_hr_models/hr_model.dart';
import '../../admin_hr_services/hr_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class EmployeeSalaryScreen extends StatefulWidget {
  const EmployeeSalaryScreen({super.key});

  @override
  State<EmployeeSalaryScreen> createState() => _EmployeeSalaryScreenState();
}

class _EmployeeSalaryScreenState extends State<EmployeeSalaryScreen> {
  final int _currentNavIndex = 0;

  List<EmployeeItem> _employees = [];
  EmployeeItem? _selectedEmployee;
  DateTime _paymentDate = DateTime.now();

  bool _isLoadingEmployees = false;
  bool _isSearching = false;
  SalaryRecord? _salaryDetail;

  @override
  void initState() {
    super.initState();
    _loadEmployeesList();
  }


  Future<void> _loadEmployeesList() async {
    setState(() => _isLoadingEmployees = true);
    final list = await HrService.fetchEmployees();
    if (!mounted) return;
    setState(() {
      _isLoadingEmployees = false;
      _employees = list;
      if (list.isNotEmpty) {
        _selectedEmployee = list.first;
      }
    });
    _searchSalary();
  }

  Future<void> _searchSalary() async {
    if (_selectedEmployee == null) {
      _showSnackBar('Please select an employee.', isError: true);
      return;
    }

    setState(() => _isSearching = true);
    final dateStr = '${_paymentDate.day}/${_paymentDate.month}/${_paymentDate.year}';
    final result = await HrService.fetchEmployeeSalary(_selectedEmployee!.empCode, dateStr);

    if (!mounted) return;
    setState(() {
      _isSearching = false;
      _salaryDetail = result;
    });
  }

  Future<void> _pickPaymentDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paymentDate,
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
      setState(() => _paymentDate = picked);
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
                'Employee Salary',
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
              'Employee Salary',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              'Select employee and date to inspect monthly salary breakdown',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 16),

            // Filter Card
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
                        Icon(Icons.payments_outlined, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Salary Search Filter',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        if (_isLoadingEmployees)
                          const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())
                        else
                          DropdownButtonFormField<EmployeeItem>(
                            initialValue: _selectedEmployee,
                            decoration: const InputDecoration(
                              labelText: 'Select Employee *',
                              prefixIcon: Icon(Icons.badge_outlined, color: AppColors.maroon),
                            ),
                            items: _employees.map((e) => DropdownMenuItem(value: e, child: Text('${e.fullName} (${e.empCode} - ${e.designation})'))).toList(),
                            onChanged: (val) => setState(() => _selectedEmployee = val),
                          ),
                        const SizedBox(height: 12),

                        InkWell(
                          onTap: _pickPaymentDate,
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Payment Date *',
                              prefixIcon: Icon(Icons.calendar_today_outlined, color: AppColors.maroon),
                            ),
                            child: Text('${_paymentDate.day}/${_paymentDate.month}/${_paymentDate.year}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(height: 16),

                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.maroon,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 46),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _isSearching ? null : _searchSalary,
                          icon: _isSearching
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.search, size: 18),
                          label: const Text('Search Salary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Salary Breakdown Result Card
            if (_isSearching)
              const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
            else if (_salaryDetail != null) ...[
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_salaryDetail!.fullName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                                Text('${_salaryDetail!.empCode} • ${_salaryDetail!.designation} (${_salaryDetail!.department})', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(8)),
                            child: Text(_salaryDetail!.status, style: const TextStyle(color: Color(0xFF15803D), fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ],
                      ),
                      const Divider(height: 24),

                      // Earnings & Deductions Grid
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Earnings
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('EARNINGS', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon, fontSize: 13)),
                                const SizedBox(height: 8),
                                _salaryRow('Basic Pay', '₹ ${_salaryDetail!.basicPay.toStringAsFixed(0)}'),
                                _salaryRow('HRA', '₹ ${_salaryDetail!.hra.toStringAsFixed(0)}'),
                                _salaryRow('Conveyance', '₹ ${_salaryDetail!.conveyance.toStringAsFixed(0)}'),
                                _salaryRow('Allowances', '₹ ${_salaryDetail!.allowances.toStringAsFixed(0)}'),
                                const Divider(),
                                _salaryRow('Gross Salary', '₹ ${_salaryDetail!.grossSalary.toStringAsFixed(0)}', isBold: true),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),

                          // Deductions
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('DEDUCTIONS', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 13)),
                                const SizedBox(height: 8),
                                _salaryRow('PF (12%)', '₹ ${_salaryDetail!.pfDeduction.toStringAsFixed(0)}'),
                                _salaryRow('Professional Tax', '₹ ${_salaryDetail!.taxDeduction.toStringAsFixed(0)}'),
                                _salaryRow('Other Deductions', '₹ ${_salaryDetail!.otherDeductions.toStringAsFixed(0)}'),
                                const SizedBox(height: 22),
                                const Divider(),
                                _salaryRow('Total Deductions', '₹ ${_salaryDetail!.totalDeductions.toStringAsFixed(0)}', isBold: true),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Net Salary Highlight Box
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.cream,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.gold),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('NET PAYABLE AMOUNT', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon, fontSize: 14)),
                            Text(
                              '₹ ${_salaryDetail!.netSalary.toStringAsFixed(0)}',
                              style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.maroon, fontSize: 20),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  Widget _salaryRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: TextStyle(fontSize: 12, fontWeight: isBold ? FontWeight.bold : FontWeight.normal))),
          Text(value, style: TextStyle(fontSize: 12, fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}
