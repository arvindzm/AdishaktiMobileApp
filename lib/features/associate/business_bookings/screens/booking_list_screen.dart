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

  Widget _headerCard({required IconData icon, required String title, required String subtitle, String? badge}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
        boxShadow: [BoxShadow(color: AppColors.maroon.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.6)),
            ),
            child: Icon(icon, color: AppColors.goldLight, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.3, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          if (badge != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.goldLight, AppColors.gold]),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              child: Text(
                badge,
                style: const TextStyle(color: AppColors.deepMaroon, fontSize: 11.5, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _headerCard(
            icon: Icons.book_online_rounded,
            title: 'Booking List',
            subtitle: 'View and filter all customer plot bookings and payment records.',
            badge: '${_filteredBookings.length} Bookings',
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
