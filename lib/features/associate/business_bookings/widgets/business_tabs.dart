import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/booking_model.dart';
import 'booking_data_table.dart';

class BusinessTabs extends StatefulWidget {
  const BusinessTabs({
    super.key,
    required this.selfBookings,
    required this.teamBookings,
  });

  final List<BookingModel> selfBookings;
  final List<BookingModel> teamBookings;

  @override
  State<BusinessTabs> createState() => _BusinessTabsState();
}

class _BusinessTabsState extends State<BusinessTabs> {
  int _selectedTabIndex = 0; // 0: Self Business, 1: Team Business

  void _exportExcel(BuildContext context) {
    final tabName = _selectedTabIndex == 0 ? 'Self Business' : 'Team Business';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Exporting $tabName report to Excel... (Feature Ready)'),
        backgroundColor: const Color(0xFF2F7D52),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeBookings = _selectedTabIndex == 0 ? widget.selfBookings : widget.teamBookings;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tab Selector Row & Export Button
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedTabIndex = 0),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _selectedTabIndex == 0 ? AppColors.maroon : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Self Business (${widget.selfBookings.length})',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: _selectedTabIndex == 0 ? Colors.white : AppColors.maroon,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedTabIndex = 1),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _selectedTabIndex == 1 ? AppColors.maroon : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Team Business (${widget.teamBookings.length})',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: _selectedTabIndex == 1 ? Colors.white : AppColors.maroon,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF2F7D52), width: 1.2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  onPressed: () => _exportExcel(context),
                  icon: const Icon(Icons.table_view_outlined, color: Color(0xFF2F7D52), size: 18),
                  label: const Text(
                    'Export Excel',
                    style: TextStyle(color: Color(0xFF2F7D52), fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Booking Table View
        BookingDataTable(
          bookings: activeBookings,
          rowsPerPage: 5,
        ),
      ],
    );
  }
}
