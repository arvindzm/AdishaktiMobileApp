import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/business_report_model.dart';
import '../services/business_report_service.dart';
import '../widgets/business_summary_card.dart';
import '../widgets/business_tabs.dart';

class BusinessReportScreen extends StatefulWidget {
  const BusinessReportScreen({super.key});

  @override
  State<BusinessReportScreen> createState() => _BusinessReportScreenState();
}

class _BusinessReportScreenState extends State<BusinessReportScreen> {
  BusinessReportModel? _reportData;
  DateTime? _fromDate;
  DateTime? _toDate;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  void _loadReport() async {
    setState(() => _isLoading = true);
    final report = await BusinessReportService.fetchBusinessReport(
      fromDate: _fromDate,
      toDate: _toDate,
    );
    if (!mounted) return;
    setState(() {
      _reportData = report;
      _isLoading = false;
    });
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
    if (_isLoading || _reportData == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(color: AppColors.maroon),
        ),
      );
    }

    final report = _reportData!;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header & Date Filter Card
          Card(
            elevation: 3,
            shadowColor: AppColors.maroon.withValues(alpha: 0.10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.line),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.all(Radius.circular(12))),
                        child: SizedBox(width: 40, height: 40, child: Icon(Icons.analytics_outlined, color: AppColors.goldLight, size: 20)),
                      ),
                      SizedBox(width: 4),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'My Self & Team Business Report',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Track individual self business vs downline team volume turnover.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 14),

                  // Date Filter Controls Row
                  Row(
                    children: [
                      Expanded(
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
                      Expanded(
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
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.maroon,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                        onPressed: _loadReport,
                        icon: const Icon(Icons.filter_list_rounded, size: 18),
                        label: const Text('Apply', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 4 Summary Cards Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 700 ? 4 : 2;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: constraints.maxWidth > 700 ? 1.5 : 1.25,
                children: [
                  // 1. Associate Profile Card
                  BusinessSummaryCard(
                    title: report.associateName,
                    subtitle: 'ID: ${report.associateId}',
                    amountValue: report.rankDesignation,
                    countText: 'ACTIVE',
                    gradientColors: const [
                      Color(0xFFB7832F),
                      Color(0xFFB7832F),
                      Color(0xFF6B0F1A),
                      Color(0xFF3A0A10),
                    ],
                    icon: Icons.workspace_premium_outlined,
                  ),

                  // 2. Self Business Card
                  BusinessSummaryCard(
                    title: 'Self Business',
                    subtitle: 'Direct Plot Sales',
                    amountValue: report.selfBusinessAmount,
                    countText: '${report.selfBookingCount} Bookings',
                    gradientColors: const [
                      Color(0xFF8E1B22),
                      Color(0xFF6B0F1A),
                      Color(0xFF3A0A10),
                    ],
                    icon: Icons.person_pin_outlined,
                  ),

                  // 3. Team Business Card
                  BusinessSummaryCard(
                    title: 'Team Business',
                    subtitle: 'Downline Team Volume',
                    amountValue: report.teamBusinessAmount,
                    countText: '${report.teamBookingCount} Bookings',
                    gradientColors: const [
                      Color(0xFF3F5E78),
                      Color(0xFF3F5E78),
                      Color(0xFF3A0A10),
                    ],
                    icon: Icons.groups_outlined,
                  ),

                  // 4. Total Combined Turnover Card
                  BusinessSummaryCard(
                    title: 'Total Combined Turnover',
                    subtitle: 'Total Network Volume',
                    amountValue: report.totalCombinedBusiness,
                    countText: '${report.totalBookingCount} Bookings',
                    gradientColors: const [
                      Color(0xFFB7832F),
                      Color(0xFFB7832F),
                      Color(0xFF8A6420),
                    ],
                    icon: Icons.payments_outlined,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // Business Tabs with Self vs Team Business Tables & Excel Export
          BusinessTabs(
            selfBookings: report.selfBookings,
            teamBookings: report.teamBookings,
          ),
          const SizedBox(height: 100), // Bottom padding for floating bottom nav bar
        ],
      ),
    );
  }
}
