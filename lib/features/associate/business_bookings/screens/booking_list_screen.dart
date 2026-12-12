import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/booking_model.dart';
import '../services/booking_service.dart';
import '../widgets/booking_data_table.dart';
import '../widgets/booking_filter_section.dart';

class BookingListScreen extends StatefulWidget {
  const BookingListScreen({super.key});

  @override
  State<BookingListScreen> createState() => _BookingListScreenState();
}

class _BookingListScreenState extends State<BookingListScreen> {
  List<BookingModel> _allBookings = [];
  List<BookingModel> _filteredBookings = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  void _loadBookings() async {
    setState(() => _isLoading = true);
    final list = await BookingService.fetchBookings();
    if (!mounted) return;
    setState(() {
      _allBookings = list;
      _filteredBookings = List.from(list);
      _isLoading = false;
    });
  }

  void _handleSearch({
    required String customerId,
    required String bookingNo,
    required String site,
    required String sector,
    required String block,
    required String plotNo,
    required DateTime? fromDate,
    required DateTime? toDate,
  }) {
    setState(() {
      _filteredBookings = _allBookings.where((b) {
        final matchesCust = customerId.isEmpty ||
            b.customerId.toLowerCase().contains(customerId.toLowerCase()) ||
            b.customerName.toLowerCase().contains(customerId.toLowerCase());

        final matchesBookingNo = bookingNo.isEmpty ||
            b.bookingNo.toLowerCase().contains(bookingNo.toLowerCase());

        final matchesSite = site == 'All Sites' || b.siteName == site;
        final matchesSector = sector == 'All Sectors' || b.sector == sector;
        final matchesBlock = block == 'All Blocks' || b.block == block;
        final matchesPlot = plotNo.isEmpty || b.plotNo.toLowerCase().contains(plotNo.toLowerCase());

        return matchesCust && matchesBookingNo && matchesSite && matchesSector && matchesBlock && matchesPlot;
      }).toList();
    });
  }

  void _handleReset() {
    setState(() {
      _filteredBookings = List.from(_allBookings);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Banner Card
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.book_online_outlined, color: AppColors.maroon, size: 22),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Booking List',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Text(
                          'View and filter all customer plot bookings and payment records.',
                          style: TextStyle(color: AppColors.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.maroon,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_filteredBookings.length} Bookings',
                      style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Booking Filters
          BookingFilterSection(
            onSearch: _handleSearch,
            onReset: _handleReset,
          ),
          const SizedBox(height: 16),

          // Booking Table / List
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: AppColors.maroon),
              ),
            )
          else
            BookingDataTable(
              bookings: _filteredBookings,
              rowsPerPage: 5,
            ),
          const SizedBox(height: 100), // Bottom padding for floating bottom nav bar
        ],
      ),
    );
  }
}
