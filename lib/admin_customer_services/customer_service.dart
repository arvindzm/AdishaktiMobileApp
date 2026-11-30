import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../core/storage/session_storage.dart';
import '../admin_associate_models/associate_model.dart';
import '../admin_associate_services/associate_service.dart';
import '../admin_customer_models/customer_model.dart';

/// Service handling data operations and HTTP API calls for Customer Registration & Directory.
class CustomerService {
  static const String webBaseUrl = 'http://192.168.1.15:5000/api';
  static const String emulatorBaseUrl = 'http://10.0.2.2:5000/api';
  static const String lanBaseUrl = 'http://192.168.1.15:5000/api';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: kIsWeb ? webBaseUrl : emulatorBaseUrl,
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 4),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  static Future<Options> _getAuthOptions() async {
    final token = await SessionStorage.getToken();
    if (token == null || token.trim().isEmpty) {
      throw Exception('Unauthorized [401]: Session token missing. Please log in again.');
    }
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  static final Map<String, AssociateRef> _associateRefCache = {};

  /// Finds the associate by EXACT code. Never returns a different associate.
  static Future<AssociateRef?> verifyAssociateCode(String code) async {
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode.isEmpty) return null;
    final cachedRef = _associateRefCache[cleanCode];
    if (cachedRef != null) return cachedRef;

    String nameOf(Map m) {
      final f = (m['firstName'] ?? m['first_name'] ?? m['name'] ?? m['fullName'] ?? '').toString().trim();
      final l = (m['lastName'] ?? m['last_name'] ?? '').toString().trim();
      return l.isNotEmpty && !f.endsWith(l) ? '$f $l'.trim() : f;
    }

    String codeOf(Map m) =>
        (m['loginId'] ?? m['associateCode'] ?? m['associateId'] ?? m['login_id'] ?? m['code'] ?? '').toString().trim().toUpperCase();

    AssociateRef found(String name, String c) =>
        _associateRefCache[cleanCode] = AssociateRef(associateCode: c.isNotEmpty ? c : cleanCode, associateName: name, isVerified: true);

    // 1) Direct lookup endpoints (working server first, full URLs)
    try {
      final options = await _getAuthOptions();
      for (final baseUrl in await AssociateService.baseUrlsToTry()) {
        var serverAnswered = false;
        for (final endpoint in ['/associates/$cleanCode', '/associates/verify/$cleanCode']) {
          try {
            final response = await _dio.get('$baseUrl$endpoint', options: options);
            serverAnswered = true;
            AssociateService.markBaseUrlWorking(baseUrl);
            final resData = response.data;
            Map? m;
            if (resData is Map) {
              if (resData['data'] is Map) {
                m = resData['data'] as Map;
              } else if (resData['associate'] is Map) {
                m = resData['associate'] as Map;
              } else if (resData['sponsor'] is Map) {
                m = resData['sponsor'] as Map;
              } else if (resData.containsKey('loginId') || resData.containsKey('associateCode') || resData.containsKey('firstName')) {
                m = resData;
              }
            }
            if (m != null) {
              final c = codeOf(m);
              final n = nameOf(m);
              // accept only the SAME associate (or a response that has no code field)
              if (n.isNotEmpty && (c.isEmpty || c == cleanCode)) return found(n, c);
            }
          } on DioException catch (e) {
            if (e.response != null) {
              serverAnswered = true;
              continue; // 404 etc. -> try next endpoint
            }
            AssociateService.markBaseUrlFailed(baseUrl, e);
            break; // server down -> try other server
          } catch (_) {}
        }
        if (serverAnswered) break;
      }
    } catch (_) {}

    // 2) Search the (cached) Direct + Level associate lists for an EXACT code match
    try {
      final lists = await Future.wait([
        AssociateService.fetchDirectAssociates().catchError((_) => <AssociateRecord>[]),
        AssociateService.fetchLevelAssociates().catchError((_) => <AssociateRecord>[]),
      ]);
      for (final list in lists) {
        for (final a in list) {
          if (a.loginId.trim().toUpperCase() == cleanCode && a.fullName.trim().isNotEmpty) {
            return found(a.fullName.trim(), a.loginId.trim());
          }
        }
      }
    } catch (_) {}

    return AssociateRef(associateCode: cleanCode, associateName: '', isVerified: false);
  }

  /// Registers a new Customer in MongoDB via POST /customers/register.
  static Future<Map<String, dynamic>> registerCustomer({
    required String associateCode,
    required String firstName,
    required String lastName,
    required String mobileNo,
    required String email,
    required String pan,
    required String relation,
    required String relationName,
    required String address,
  }) async {
    final payload = {
      'associateCode': associateCode,
      'firstName': firstName,
      'lastName': lastName,
      'mobileNo': mobileNo,
      'email': email,
      'pan': pan,
      'relation': relation,
      'relationName': relationName,
      'address': address,
    };

    DioException? lastDioError;

    for (final baseUrl in await AssociateService.baseUrlsToTry()) {
      _dio.options.baseUrl = baseUrl;
      try {
        final options = (await _getAuthOptions()).copyWith(
          sendTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 20),
        );
        final response = await _dio.post(
          '$baseUrl/customers/register',
          data: payload,
          options: options,
        );

        if (response.statusCode == 201 || response.statusCode == 200) {
          final resData = response.data;
          Map<String, dynamic>? dataMap;

          if (resData is Map) {
            if (resData['data'] is Map) {
              dataMap = Map<String, dynamic>.from(resData['data']);
            } else if (resData['customer'] is Map) {
              dataMap = Map<String, dynamic>.from(resData['customer']);
            } else {
              dataMap = Map<String, dynamic>.from(resData);
            }
          }

          final customerRecord = dataMap != null ? CustomerRecord.fromJson(dataMap) : null;
          final msg = resData is Map ? resData['message']?.toString() : null;

          AssociateService.markBaseUrlWorking(baseUrl);
          clearCache(); // new customer -> Customer list reloads fresh
          return {
            'success': true,
            'message': msg ?? 'Customer registered successfully.',
            'customer': customerRecord,
            'raw': resData,
          };
        }
      } on DioException catch (e) {
        lastDioError = e;
        if (e.response?.statusCode == 404) continue;
        if (e.response != null) break; // server answered with an error -> do not send to the other server
        AssociateService.markBaseUrlFailed(baseUrl, e);
      } catch (e) {
        return {'success': false, 'message': e.toString()};
      }
    }

    if (lastDioError != null) {
      if (lastDioError.response?.data is Map) {
        final errMap = lastDioError.response?.data as Map;
        final errorMsg = errMap['message']?.toString() ?? errMap['error']?.toString();
        if (errorMsg != null && errorMsg.isNotEmpty) {
          return {'success': false, 'message': errorMsg};
        }
      }
      return {
        'success': false,
        'message': 'HTTP ${lastDioError.response?.statusCode ?? "Error"}: ${lastDioError.message}',
      };
    }

    return {
      'success': false,
      'message': 'Unable to connect to Customer registration backend API.',
    };
  }

  /// Finds the customer array inside any response shape:
  /// [..], {data:[..]}, {customers:[..]}, {data:{customers:[..]}}, {data:{docs:[..]}}, {result:[..]} ...
  static List<dynamic>? _findList(dynamic d, [int depth = 0]) {
    if (d is List) return d;
    if (d is! Map || depth > 3) return null;
    for (final k in ['customers', 'data', 'records', 'docs', 'items', 'rows', 'result', 'results', 'list']) {
      final v = d[k];
      if (v is List) return v;
    }
    for (final k in ['data', 'result', 'payload']) {
      final v = d[k];
      if (v is Map) {
        final inner = _findList(v, depth + 1);
        if (inner != null) return inner;
      }
    }
    return null;
  }

  static List<CustomerRecord>? _customerCache;
  static DateTime? _customerCacheAt;
  static String? _customerEndpoint; // remembers which endpoint works for this login
  static String? _customerCacheToken; // cache belongs to this login only

  static void clearCache() {
    _customerCache = null;
    _customerCacheAt = null;
    _customerEndpoint = null;
    _customerCacheToken = null;
  }

  /// Fetches real customers belonging to the logged-in Associate via GET /customers/my-customers.
  static Future<List<CustomerRecord>> fetchCustomers({
    String? customerId,
    String? customerName,
    String? associateId,
    String? associateName,
    DateTime? fromDate,
    DateTime? toDate,
    bool forceRefresh = false,
  }) async {
    final token = await SessionStorage.getToken() ?? '';
    if (_customerCacheToken != token) clearCache(); // different user logged in
    final fresh = _customerCache != null &&
        _customerCacheAt != null &&
        DateTime.now().difference(_customerCacheAt!) < AssociateService.listCacheTtl;

    List<CustomerRecord>? fetchedList = (!forceRefresh && fresh) ? _customerCache : null;

    if (fetchedList == null) {
      Object? lastError;
      try {
        final options = await _getAuthOptions();
        final role = (await SessionStorage.getRole())?.trim().toLowerCase() ?? '';
        // Admin needs ALL customers; associate only his own customers.
        final endpoints = _customerEndpoint != null
            ? [_customerEndpoint!]
            : (role == 'admin'
                ? const ['/customers', '/customers/all', '/admin/customers', '/customers/list', '/customers/my-customers']
                : const ['/customers/my-customers', '/customers']);

        outer:
        for (final baseUrl in await AssociateService.baseUrlsToTry()) {
          List<CustomerRecord>? emptyAnswer;
          for (final endpoint in endpoints) {
            try {
              final response = await _dio.get('$baseUrl$endpoint', options: options);
              AssociateService.markBaseUrlWorking(baseUrl);
              if (response.statusCode == 200) {
                final rawList = _findList(response.data);
                if (rawList != null) {
                  final list = rawList
                      .whereType<Map>()
                      .map((item) => CustomerRecord.fromJson(Map<String, dynamic>.from(item)))
                      .toList();
                  if (list.isEmpty && endpoint != endpoints.last) {
                    emptyAnswer = list; // e.g. my-customers is empty for admin -> try the next endpoint
                    continue;
                  }
                  debugPrint('[CustomerService] $endpoint -> ${list.length} customers'
                      '${rawList.isNotEmpty && rawList.first is Map ? ' keys: ${(rawList.first as Map).keys.toList()}' : ''}');
                  fetchedList = list;
                  if (list.isNotEmpty) _customerEndpoint = endpoint;
                  _customerCache = list;
                  _customerCacheAt = DateTime.now();
                  _customerCacheToken = token;
                  break outer;
                }
              }
            } on DioException catch (e) {
              lastError = e;
              AssociateService.markBaseUrlFailed(baseUrl, e);
              if (e.type == DioExceptionType.connectionError || e.type == DioExceptionType.connectionTimeout) {
                continue outer; // this server is down -> try the other server
              }
              // 403/404 etc. -> try next endpoint on same server
            }
          }
          if (emptyAnswer != null) {
            fetchedList = emptyAnswer;
            _customerCache = emptyAnswer;
            _customerCacheAt = DateTime.now();
            _customerCacheToken = token;
          }
          break; // server answered -> do not try the other server
        }
      } catch (e) {
        lastError = e;
      }
      fetchedList ??= _customerCache ?? <CustomerRecord>[]; // offline -> last data
      if (fetchedList.isEmpty && lastError is DioException &&
          (lastError.type == DioExceptionType.connectionError || lastError.type == DioExceptionType.connectionTimeout)) {
        throw Exception('Server not reachable. Please check backend / internet and try again.');
      }
    }

    // Apply local filters (instant, no extra API call)
    final cId = (customerId ?? '').toLowerCase();
    final cName = (customerName ?? '').toLowerCase();
    final aId = (associateId ?? '').toLowerCase();
    final aName = (associateName ?? '').toLowerCase();
    return fetchedList.where((record) {
      if (cId.isNotEmpty && !record.customerId.toLowerCase().contains(cId)) return false;
      if (cName.isNotEmpty && !record.fullName.toLowerCase().contains(cName)) return false;
      if (aId.isNotEmpty && !record.associateId.toLowerCase().contains(aId)) return false;
      if (aName.isNotEmpty && !record.associateName.toLowerCase().contains(aName)) return false;
      if (!AssociateService.inDateRange(record.joiningDate, fromDate, toDate)) return false;
      return true;
    }).toList();
  }

  static String? _countEndpoint; // remembers the count API that works
  static bool _noCountEndpoint = false; // server has no count API -> use list length

  /// Total customers for the Admin dashboard. Fast: working server first, remembers the
  /// count endpoint, and falls back to the (cached) customer list length.
  static Future<int> fetchTotalCustomersCount({bool forceRefresh = false}) async {
    int? parseCount(dynamic d) {
      if (d is int) return d;
      if (d is num) return d.toInt();
      if (d is String) return int.tryParse(d);
      if (d is Map) {
        for (final k in ['totalCount', 'count', 'total', 'totalCustomers', 'customers']) {
          final v = parseCount(d[k]);
          if (v != null) return v;
        }
        if (d['data'] != null) return parseCount(d['data']);
      }
      return null;
    }

    if (!_noCountEndpoint) {
      try {
        final options = await _getAuthOptions();
        final endpoints = _countEndpoint != null
            ? [_countEndpoint!]
            : const ['/customers/count', '/customers/total-count', '/reports/customer-count'];
        var serverAnswered = false;
        outer:
        for (final baseUrl in await AssociateService.baseUrlsToTry()) {
          for (final endpoint in endpoints) {
            try {
              final response = await _dio.get('$baseUrl$endpoint', options: options);
              serverAnswered = true;
              AssociateService.markBaseUrlWorking(baseUrl);
              final count = response.statusCode == 200 ? parseCount(response.data) : null;
              if (count != null && count > 0) {
                _countEndpoint = endpoint;
                return count;
              }
            } on DioException catch (e) {
              if (e.response != null) {
                serverAnswered = true;
                continue; // 404 etc. -> next endpoint
              }
              AssociateService.markBaseUrlFailed(baseUrl, e);
              continue outer; // server down -> other server
            }
          }
          break;
        }
        if (serverAnswered && _countEndpoint == null) _noCountEndpoint = true;
      } catch (_) {}
    }

    try {
      final list = await fetchCustomers(forceRefresh: forceRefresh);
      return list.length;
    } catch (e) {
      throw Exception('Failed to fetch total customer count: ${e.toString().replaceFirst('Exception: ', '')}');
    }
  }
}
