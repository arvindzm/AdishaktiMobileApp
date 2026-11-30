import 'booking_model.dart';

class BusinessReportModel {
  final String associateId;
  final String associateName;
  final String rankDesignation;
  final String selfBusinessAmount;
  final int selfBookingCount;
  final String teamBusinessAmount;
  final int teamBookingCount;
  final String totalCombinedBusiness;
  final int totalBookingCount;
  final List<BookingModel> selfBookings;
  final List<BookingModel> teamBookings;

  const BusinessReportModel({
    required this.associateId,
    required this.associateName,
    required this.rankDesignation,
    required this.selfBusinessAmount,
    required this.selfBookingCount,
    required this.teamBusinessAmount,
    required this.teamBookingCount,
    required this.totalCombinedBusiness,
    required this.totalBookingCount,
    required this.selfBookings,
    required this.teamBookings,
  });

  static BusinessReportModel get sampleReport => BusinessReportModel(
        associateId: 'AS-10294',
        associateName: 'Rajesh Sharma',
        rankDesignation: 'Root (25%)',
        selfBusinessAmount: '₹ 48,75,000',
        selfBookingCount: 3,
        teamBusinessAmount: '₹ 37,00,000',
        teamBookingCount: 2,
        totalCombinedBusiness: '₹ 85,75,000',
        totalBookingCount: 5,
        selfBookings: BookingModel.sampleBookings.where((b) => b.isSelf).toList(),
        teamBookings: BookingModel.sampleBookings.where((b) => !b.isSelf).toList(),
      );
}
