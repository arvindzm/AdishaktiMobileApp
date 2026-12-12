import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/booking_model.dart';
import 'plot_status_badge.dart';

class BookingDataTable extends StatefulWidget {
  const BookingDataTable({
    super.key,
    required this.bookings,
    this.rowsPerPage = 4,
  });

  final List<BookingModel> bookings;
  final int rowsPerPage;

  @override
  State<BookingDataTable> createState() => _BookingDataTableState();
}

class _BookingDataTableState extends State<BookingDataTable> {
  int _currentPage = 0;

  void _showBookingDetails(BuildContext context, BookingModel b) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: AppColors.cream,
                        child: Icon(Icons.bookmark_outline, color: AppColors.maroon),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.bookingNo, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                          Text('Date: ${b.bookingDate}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ],
                  ),
                  PlotStatusBadge(status: b.status),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),

              _detailRow('Customer Name', b.customerName),
              _detailRow('Customer ID', b.customerId),
              _detailRow('Mobile Number', b.customerMobile),
              _detailRow('Site Name', b.siteName),
              _detailRow('Plot Details', '${b.plotNo} (${b.sector}, ${b.block})'),
              _detailRow('Area (Sq.Ft.)', b.plotAreaSqFt),
              _detailRow('Total Plot Cost', b.totalAmount, isBold: true),
              _detailRow('Paid Amount', b.paidAmount, isBold: true, color: const Color(0xFF2F7D52)),
              _detailRow('Commission Earned', b.commissionEarned, isBold: true, color: AppColors.maroon),
              _detailRow('Booked By', b.associateName),

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.maroon,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => Navigator.pop(modalContext),
                  child: const Text('Close Details'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              fontSize: 13.5,
              color: color ?? AppColors.text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          children: [
            Icon(Icons.bookmark_remove_outlined, size: 54, color: AppColors.maroon.withValues(alpha: 0.4)),
            const SizedBox(height: 12),
            const Text(
              'No Booking Records Found',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.maroon),
            ),
            const SizedBox(height: 6),
            const Text(
              'No bookings match the search filters. Try adjusting your search criteria.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.bookings.isEmpty) {
      return _buildEmptyState();
    }

    final totalPages = (widget.bookings.length / widget.rowsPerPage).ceil();
    final startIdx = _currentPage * widget.rowsPerPage;
    final endIdx = (startIdx + widget.rowsPerPage < widget.bookings.length)
        ? startIdx + widget.rowsPerPage
        : widget.bookings.length;

    final pagedBookings = widget.bookings.sublist(startIdx, endIdx);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
      ),
      child: Column(
        children: [
          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: const BoxDecoration(
              color: Color(0xFF3A0A10),
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: const Row(
              children: [
                Expanded(flex: 3, child: Text('Booking & Plot', style: TextStyle(color: Color(0xFFC9A24A), fontWeight: FontWeight.bold, fontSize: 12))),
                Expanded(flex: 3, child: Text('Customer Info', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                Expanded(flex: 2, child: Text('Amount / Paid', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                SizedBox(width: 80, child: Text('Status', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
              ],
            ),
          ),

          // ListView Rows
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: pagedBookings.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final b = pagedBookings[index];
              return InkWell(
                onTap: () => _showBookingDetails(context, b),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      // Booking & Plot Column
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.bookingNo,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.maroon),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${b.plotNo} (${b.sector})',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.text),
                            ),
                            Text(
                              b.siteName,
                              style: const TextStyle(fontSize: 11, color: AppColors.muted),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),

                      // Customer Info Column
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.customerName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              b.customerId,
                              style: const TextStyle(fontSize: 11, color: AppColors.muted),
                            ),
                            Text(
                              b.bookingDate,
                              style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),

                      // Amount & Paid Column
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.totalAmount,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Paid: ${b.paidAmount}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2F7D52)),
                            ),
                          ],
                        ),
                      ),

                      // Status Badge Column
                      SizedBox(
                        width: 80,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: PlotStatusBadge(status: b.status, compact: true),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Pagination Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF6F0),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
              border: Border(top: BorderSide(color: Colors.grey.withValues(alpha: 0.2))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Showing ${startIdx + 1}-$endIdx of ${widget.bookings.length} bookings',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left_rounded, size: 20),
                      onPressed: _currentPage > 0 ? () => setState(() => _currentPage--) : null,
                    ),
                    Text(
                      'Page ${_currentPage + 1} / $totalPages',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.maroon),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded, size: 20),
                      onPressed: _currentPage < totalPages - 1 ? () => setState(() => _currentPage++) : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
