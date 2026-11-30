import '../models/business_report_model.dart';

class BusinessReportService {
  /// Prepared for future API integration: fetches self and team business report.
  static Future<BusinessReportModel> fetchBusinessReport({
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    // Returns local demo report prepared for future API calls
    return BusinessReportModel.sampleReport;
  }
}
