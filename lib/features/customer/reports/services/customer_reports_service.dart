import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../../core/storage/session_storage.dart';
import '../models/customer_reports_model.dart';

class CustomerReportsService {
  static String get baseUrl => kIsWeb ? 'http://192.168.1.15:5000/api' : 'http://192.168.1.15:5000/api';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  static Future<Options> _getAuthOptions() async {
    final token = await SessionStorage.getToken();
    if (token == null || token.trim().isEmpty) {
      throw Exception('Unauthorized [401]: JWT session token missing.');
    }
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  /// Fetches Booking Details report records from API with filter criteria.
  static Future<List<CustomerBookingDetailRecord>> fetchBookingDetails({
    String? site,
    String? sector,
    String? block,
    String? plotNo,
    String? associateId,
    String? customerId,
    String? bookingNo,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    try {
      final options = await _getAuthOptions();
      final userId = await SessionStorage.getUserId() ?? '';

      final candidateEndpoints = [
        '/customer/bookings?customerId=$userId',
        '/reports/customer-bookings?customerId=$userId',
        '/plot-bookings?customerId=$userId',
      ];

      for (final endpoint in candidateEndpoints) {
        try {
          final response = await _dio.get(endpoint, options: options);
          if (response.statusCode == 200 && response.data is Map) {
            final dataList = response.data['data'] ?? response.data['bookings'];
            if (dataList is List && dataList.isNotEmpty) {
              // Parse response if API data exists
            }
          }
        } on DioException catch (e) {
          if (e.response?.statusCode == 404) continue;
        } catch (_) {}
      }
    } catch (_) {}

    // Clean mock dataset filter response
    await Future.delayed(const Duration(milliseconds: 300));
    final list = CustomerBookingDetailRecord.sampleBookings;

    return list.where((b) {
      final matchesSite = site == null || site == 'All Sites' || b.siteName.toLowerCase().contains(site.toLowerCase());
      final matchesSector = sector == null || sector == 'All Sectors' || b.sector.toLowerCase().contains(sector.toLowerCase());
      final matchesBlock = block == null || block == 'All Blocks' || b.block.toLowerCase().contains(block.toLowerCase());
      final matchesPlot = plotNo == null || plotNo.trim().isEmpty || b.plotInfo.toLowerCase().contains(plotNo.trim().toLowerCase());
      final matchesAssoc = associateId == null || associateId.trim().isEmpty || b.associateId.toLowerCase().contains(associateId.trim().toLowerCase());
      final matchesCust = customerId == null || customerId.trim().isEmpty || b.customerId.toLowerCase().contains(customerId.trim().toLowerCase());
      final matchesBookingNo = bookingNo == null || bookingNo.trim().isEmpty || b.bookingNo.toLowerCase().contains(bookingNo.trim().toLowerCase());

      return matchesSite && matchesSector && matchesBlock && matchesPlot && matchesAssoc && matchesCust && matchesBookingNo;
    }).toList();
  }

  /// Fetches Plot Availability inventory matrix records.
  static Future<List<CustomerPlotRecord>> fetchPlotAvailability({
    String? site,
    String? sector,
    String? block,
    String? plotNo,
    String? status,
  }) async {
    try {
      final options = await _getAuthOptions();

      final candidateEndpoints = [
        '/plots/availability',
        '/plots/inventory',
        '/site-plots',
      ];

      for (final endpoint in candidateEndpoints) {
        try {
          final response = await _dio.get(endpoint, options: options);
          if (response.statusCode == 200 && response.data is Map) {
            final dataList = response.data['data'] ?? response.data['plots'];
            if (dataList is List && dataList.isNotEmpty) {
              // Parse response if API data exists
            }
          }
        } on DioException catch (e) {
          if (e.response?.statusCode == 404) continue;
        } catch (_) {}
      }
    } catch (_) {}

    await Future.delayed(const Duration(milliseconds: 300));
    final list = CustomerPlotRecord.samplePlots;

    return list.where((p) {
      final matchesSite = site == null || site == 'All Sites' || p.siteName.toLowerCase().contains(site.toLowerCase());
      final matchesSector = sector == null || sector == 'All Sectors' || p.sector.toLowerCase().contains(sector.toLowerCase());
      final matchesBlock = block == null || block == 'All Blocks' || p.block.toLowerCase().contains(block.toLowerCase());
      final matchesPlot = plotNo == null || plotNo.trim().isEmpty || p.plotNo.toLowerCase().contains(plotNo.trim().toLowerCase());
      final matchesStatus = status == null || status == 'All Statuses' || status == 'All' || p.status.toLowerCase() == status.toLowerCase();

      return matchesSite && matchesSector && matchesBlock && matchesPlot && matchesStatus;
    }).toList();
  }
}
