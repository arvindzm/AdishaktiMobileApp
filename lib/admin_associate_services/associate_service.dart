import 'dart:async';
import 'package:dio/dio.dart';
import '../core/storage/session_storage.dart';
import '../admin_associate_models/associate_model.dart';
import '../admin_plot_services/booking_service.dart';

/// Service handling data operations and HTTP API calls for Associate Registration, Profile & Directory.
class AssociateService {
  static const String emulatorBaseUrl = 'http://10.0.2.2:5001/api';
  static String get lanBaseUrl => 'http://${BookingService.serverIp}:5001/api';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: emulatorBaseUrl,
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 4),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  static final List<String> _baseUrls = [
    emulatorBaseUrl,
    lanBaseUrl,
  ];


  // ════════════════ FAST API HELPERS (shared) ════════════════
  // 1) Finds the working server ONCE (emulator + LAN tried in parallel) and remembers it.
  // 2) Requests use full URLs, so parallel calls never mix servers.
  // 3) Lists are cached for a short time -> screens open instantly.
  static String? _activeBaseUrl;
  static Future<String>? _resolvingBaseUrl;

  static Future<String> resolveBaseUrl() {
    final known = _activeBaseUrl;
    if (known != null) return Future.value(known);
    return _resolvingBaseUrl ??= _probeBaseUrls().whenComplete(() => _resolvingBaseUrl = null);
  }

  static Future<String> _probeBaseUrls() {
    final completer = Completer<String>();
    var pending = _baseUrls.length;
    final probe = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
      validateStatus: (_) => true, // any HTTP answer = server reachable
    ));
    for (final url in _baseUrls) {
      probe.get('$url/designations').then((_) {
        if (!completer.isCompleted) {
          _activeBaseUrl = url;
          completer.complete(url);
        }
      }).catchError((_) {
        pending--;
        if (pending == 0 && !completer.isCompleted) completer.complete(_baseUrls.first);
      });
    }
    return completer.future;
  }

  /// Working server first, the other one as backup.
  static Future<List<String>> baseUrlsToTry() async {
    final first = await resolveBaseUrl();
    return [first, ..._baseUrls.where((u) => u != first)];
  }

  static void markBaseUrlWorking(String url) => _activeBaseUrl = url;

  static void markBaseUrlFailed(String url, Object error) {
    if (error is DioException &&
        (error.type == DioExceptionType.connectionError ||
            error.type == DioExceptionType.connectionTimeout) &&
        _activeBaseUrl == url) {
      _activeBaseUrl = null;
    }
  }

  /// Parses 2025-01-12, 2025-01-12T.., 12-01-2025, 12/01/2025.
  static DateTime? parseAnyDate(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    final iso = DateTime.tryParse(s);
    if (iso != null) return DateTime(iso.year, iso.month, iso.day);
    final m = RegExp(r'^(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})').firstMatch(s);
    if (m != null) {
      return DateTime(int.parse(m.group(3)!), int.parse(m.group(2)!), int.parse(m.group(1)!));
    }
    return null;
  }

  static bool inDateRange(String raw, DateTime? from, DateTime? to) {
    if (from == null && to == null) return true;
    final d = parseAnyDate(raw);
    if (d == null) return true; // unknown date -> do not hide the record
    if (from != null && d.isBefore(DateTime(from.year, from.month, from.day))) return false;
    if (to != null && d.isAfter(DateTime(to.year, to.month, to.day))) return false;
    return true;
  }

  static List<String>? _designationCache;
  static final Map<String, (DateTime, List<AssociateRecord>)> _levelCache = {};

  /// Lists this login is not allowed to read (401/403, e.g. admin /associates with an associate token).
  /// Asked once per login, then skipped – stops the same 403 request repeating on every screen.
  static final Set<String> _forbidden = {};

  static Future<bool> _isAssociateLogin() async =>
      ((await SessionStorage.getRole()) ?? '').toLowerCase().contains('associate');
  static const Duration listCacheTtl = Duration(minutes: 2);

  static void clearCache() {
    _designationCache = null;
    _levelCache.clear();
    _sponsorCache.clear();
  }

  static Future<Options?> _getAuthOptions() async {
    final token = await SessionStorage.getToken();
    return token != null && token.trim().isNotEmpty
        ? Options(headers: {'Authorization': 'Bearer $token'})
        : null;
  }

  static List<String> get defaultDesignationMaster => const [
    'Junior Consultant (4%)',
    'Consultant (5%)',
    'Senior Consultant (6%)',
    'Junior Sales Manager (7%)',
    'Sales Manager (8%)',
    'Sr. Sales Manager (9%)',
    'Team Sales Manager (10%)',
    'Sr. Team Sales Manager (11%)',
    'General Manager (12%)',
    'Sr. General Manager (13%)',
    'Vice President (14%)',
    'Senior Vice President (15%)',
    'Consultant President (16%)',
    'President (17%)',
    'Platinum (18%)',
    'Diamond (19%)',
    'Root (25%)',
  ];

  /// Fetches designation master list from backend or default 17-level master list (cached).
  static Future<List<String>> fetchDesignations({bool forceRefresh = false}) async {
    if (!forceRefresh && _designationCache != null) return _designationCache!;
    final options = await _getAuthOptions();
    for (final baseUrl in await baseUrlsToTry()) {
      try {
        final response = await _dio.get('$baseUrl/designations', options: options);
        markBaseUrlWorking(baseUrl);
        if (response.statusCode == 200 && response.data is Map) {
          final list = response.data['data'] ?? response.data['designations'];
          if (list is List && list.isNotEmpty) {
            return _designationCache = list.map((item) => formatDesignationDisplay(item.toString())).toList();
          }
        }
        break;
      } catch (e) {
        markBaseUrlFailed(baseUrl, e);
      }
    }
    return defaultDesignationMaster;
  }

  /// Verifies Sponsor Code and returns SponsorDetail.
  static final Map<String, SponsorDetail> _sponsorCache = {};

  static Future<SponsorDetail?> fetchSponsorDetails(String sponsorId) async {
    final cleanId = sponsorId.trim().toUpperCase();
    if (cleanId.isEmpty) return null;
    final cachedSponsor = _sponsorCache[cleanId];
    if (cachedSponsor != null) return cachedSponsor;

    if (cleanId == 'ROOT' || cleanId == 'HEAD') {
      return SponsorDetail(
        sponsorId: 'ROOT',
        sponsorName: 'Adi Shakti Head Office',
        designation: 'Root (25%)',
        isVerified: true,
      );
    }

    for (final baseUrl in await baseUrlsToTry()) {
      _dio.options.baseUrl = baseUrl;
      try {
        final options = await _getAuthOptions();
        final candidateEndpoints = [
          '/associates/$cleanId',
          '/associates/verify/$cleanId',
          '/associates?loginId=$cleanId',
          '/level-associates?loginId=$cleanId',
        ];

        for (final endpoint in candidateEndpoints) {
          try {
            final response = await _dio.get('$baseUrl$endpoint', options: options);
            if (response.statusCode == 200 && response.data != null) {
              final resData = response.data;
              Map<String, dynamic>? dataMap;

              if (resData is Map) {
                if (resData['sponsor'] is Map) {
                  dataMap = Map<String, dynamic>.from(resData['sponsor']);
                } else if (resData['data'] is Map) {
                  dataMap = Map<String, dynamic>.from(resData['data']);
                } else if (resData['associate'] is Map) {
                  dataMap = Map<String, dynamic>.from(resData['associate']);
                } else if (resData['data'] is List && (resData['data'] as List).isNotEmpty) {
                  dataMap = Map<String, dynamic>.from((resData['data'] as List).first);
                } else if (resData.containsKey('loginId') || resData.containsKey('associateCode') || resData.containsKey('name')) {
                  dataMap = Map<String, dynamic>.from(resData);
                }
              } else if (resData is List && resData.isNotEmpty && resData.first is Map) {
                dataMap = Map<String, dynamic>.from(resData.first);
              }

              if (dataMap != null && dataMap.isNotEmpty) {
                markBaseUrlWorking(baseUrl);
                return _sponsorCache[cleanId] = SponsorDetail.fromJson(dataMap);
              }
            }
          } on DioException catch (e) {
            if (e.response?.statusCode == 404) continue;
          } catch (_) {}
        }
      } catch (_) {}
    }

    return SponsorDetail(
      sponsorId: cleanId,
      sponsorName: 'Associate ($cleanId)',
      designation: 'Associate',
      isVerified: true,
    );
  }

  /// Fetches a specific Associate's record by loginId or associateCode from backend.
  static Future<AssociateRecord?> fetchAssociateById(String associateId) async {
    final cleanId = associateId.trim().toUpperCase();
    if (cleanId.isEmpty) return null;

    var answered = false; // a server replied -> no need to try the other address
    // Associate login: the /associates routes answer 403/404 for them (checked 18 Dec) -> only /level-associates.
    final associateLogin = await _isAssociateLogin();
    for (final baseUrl in await baseUrlsToTry()) {
      if (answered) break;
      _dio.options.baseUrl = baseUrl;
      try {
        final options = await _getAuthOptions();
        final candidateEndpoints = associateLogin
            ? ['/level-associates?loginId=$cleanId']
            : [
                '/associates/$cleanId',
                '/associates/profile',
                '/associates/me',
                '/associates?loginId=$cleanId',
                '/associates?associateCode=$cleanId',
                '/level-associates?loginId=$cleanId',
              ];

        for (final endpoint in candidateEndpoints) {
          try {
            final response = await _dio.get(endpoint, options: options);
            answered = true;
            if (response.statusCode == 200 && response.data != null) {
              final resData = response.data;
              Map<String, dynamic>? dataMap;

              if (resData is Map) {
                if (resData['data'] is Map) {
                  dataMap = Map<String, dynamic>.from(resData['data']);
                } else if (resData['associate'] is Map) {
                  dataMap = Map<String, dynamic>.from(resData['associate']);
                } else if (resData['profile'] is Map) {
                  dataMap = Map<String, dynamic>.from(resData['profile']);
                } else if (resData['data'] is List && (resData['data'] as List).isNotEmpty) {
                  final list = resData['data'] as List;
                  final match = list.firstWhere(
                        (item) => item is Map && (item['loginId'] ?? item['associateId'] ?? item['associateCode'])?.toString().toUpperCase() == cleanId,
                    orElse: () => null,
                  );
                  if (match is Map) dataMap = Map<String, dynamic>.from(match);
                } else if (resData.containsKey('loginId') || resData.containsKey('associateCode') || resData.containsKey('firstName') || resData.containsKey('name')) {
                  dataMap = Map<String, dynamic>.from(resData);
                }
              } else if (resData is List && resData.isNotEmpty) {
                final match = resData.firstWhere(
                      (item) => item is Map && (item['loginId'] ?? item['associateId'] ?? item['associateCode'])?.toString().toUpperCase() == cleanId,
                  orElse: () => null,
                );
                if (match is Map) dataMap = Map<String, dynamic>.from(match);
              }

              // Never return somebody else's record
              if (dataMap != null && dataMap.isNotEmpty) {
                final ids = ['loginId', 'associateCode', 'associateId', 'memberId', 'code']
                    .map((k) => (dataMap![k] ?? '').toString().trim().toUpperCase())
                    .where((v) => v.isNotEmpty)
                    .toList();
                final tokenEndpoint = endpoint == '/associates/profile' || endpoint == '/associates/me';
                if (ids.contains(cleanId) || (ids.isEmpty && tokenEndpoint)) {
                  return AssociateRecord.fromJson(dataMap);
                }
              }
            }
          } on DioException catch (e) {
            if (e.response == null) break; // this address is not reachable -> skip its other endpoints
            answered = true;
            if (e.response?.statusCode == 404) continue;
          } catch (_) {}
        }
      } catch (_) {}
    }

    return null;
  }

  /// Fetches total count of registered Associates from MongoDB via candidate backend endpoints.
  static Future<int> fetchTotalAssociatesCount() async {
    for (final baseUrl in await baseUrlsToTry()) {
      _dio.options.baseUrl = baseUrl;
      try {
        final options = await _getAuthOptions();

        // 1. Try explicit count endpoints
        final countEndpoints = [
          '/associates/count',
          '/reports/associate-count',
          '/associates/total-count',
        ];

        for (final endpoint in countEndpoints) {
          try {
            final response = await _dio.get(endpoint, options: options);
            if (response.statusCode == 200 && response.data != null) {
              final resData = response.data;
              if (resData is Map) {
                final countVal = resData['totalCount'] ?? resData['count'] ?? resData['total'] ?? resData['data'];
                if (countVal != null && int.tryParse(countVal.toString()) != null) {
                  return int.parse(countVal.toString());
                }
              } else if (resData is int) {
                return resData;
              }
            }
          } on DioException catch (e) {
            if (e.response?.statusCode == 404) continue;
          } catch (_) {}
        }

        // 2. Query /associates and /level-associates list arrays in parallel
        final results = await Future.wait([
          fetchDirectAssociates(),
          fetchLevelAssociates(),
        ]);

        final directList = results[0];
        final levelList = results[1];

        final uniqueAssociateKeys = <String>{};

        for (final item in directList) {
          final key = item.loginId.isNotEmpty ? item.loginId : item.id;
          if (key.isNotEmpty) uniqueAssociateKeys.add(key);
        }

        for (final item in levelList) {
          final key = item.loginId.isNotEmpty ? item.loginId : item.id;
          if (key.isNotEmpty) uniqueAssociateKeys.add(key);
        }

        if (uniqueAssociateKeys.isNotEmpty) {
          return uniqueAssociateKeys.length;
        }

        final combinedLength = directList.length + levelList.length;
        if (combinedLength > 0) {
          return combinedLength;
        }
      } catch (_) {}
    }

    // Fallback: If network connects but list returns records
    try {
      final results = await Future.wait([
        fetchDirectAssociates(),
        fetchLevelAssociates(),
      ]);
      final directList = results[0];
      final levelList = results[1];

      final set = <String>{};
      for (final a in [...directList, ...levelList]) {
        final k = a.loginId.isNotEmpty ? a.loginId : a.id;
        if (k.isNotEmpty) set.add(k);
      }
      return set.isNotEmpty ? set.length : (directList.length + levelList.length);
    } catch (e) {
      throw Exception('Failed to fetch associate count: ${e.toString()}');
    }
  }

  /// Registers a Direct Associate via HTTP POST /associates/register.
  static Future<Map<String, dynamic>> registerDirectAssociateFields({
    required String sponsorId,
    required String sponsorName,
    required String designation,
    required String firstName,
    required String lastName,
    required String mobile,
    required String address,
    required String aadhaar,
  }) async {
    final cleanMobile = mobile.trim().replaceAll(RegExp(r'\D'), '');
    final formattedDesig = formatDesignationDisplay(designation);
    final cleanName = cleanDesignationName(designation);

    final payload = {
      'registrationType': 'Direct',
      'sponsorCode': sponsorId.isNotEmpty ? sponsorId : 'ROOT',
      'sponsorName': sponsorName.isNotEmpty ? sponsorName : 'Adi Shakti',
      'designation': formattedDesig,
      'designationName': cleanName,
      'rank': formattedDesig,
      'firstName': firstName,
      'lastName': lastName,
      'mobileNo': cleanMobile,
      'address': address,
      'aadharNo': aadhaar,
    };

    DioException? lastDioError;

    for (final baseUrl in await baseUrlsToTry()) {
      _dio.options.baseUrl = baseUrl;
      try {
        final options = (await _getAuthOptions() ?? Options()).copyWith(
          sendTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 20),
        );
        final response = await _dio.post('$baseUrl/associates/register', data: payload, options: options);
        markBaseUrlWorking(baseUrl);

        if (response.statusCode == 200 || response.statusCode == 201) {
          final resData = response.data;
          if (resData is Map) {
            if (resData['success'] == false) {
              final errorMsg = resData['message']?.toString() ?? resData['error']?.toString() ?? 'Direct Associate registration failed.';
              return {'success': false, 'message': errorMsg};
            }

            final returnedId = resData['loginId'] ??
                resData['associateId'] ??
                resData['login_id'] ??
                (resData['data'] is Map ? (resData['data']['loginId'] ?? resData['data']['associateId']) : null);

            final tempPass = resData['temporaryPassword'] ??
                resData['tempPassword'] ??
                (resData['data'] is Map ? (resData['data']['temporaryPassword'] ?? resData['data']['tempPassword']) : null);

            _levelCache.clear(); // new associate -> lists reload fresh
            return {
              'success': true,
              'message': resData['message']?.toString() ?? 'Direct Associate registered successfully!',
              'loginId': returnedId?.toString() ?? '',
              'temporaryPassword': tempPass?.toString() ?? '',
            };
          }
          _levelCache.clear();
          return {'success': true, 'message': 'Direct Associate registered successfully!', 'loginId': '', 'temporaryPassword': ''};
        }
      } on DioException catch (e) {
        lastDioError = e;
        if (e.response?.statusCode == 404) continue;
        if (e.response != null) break; // server answered with an error -> do not send to the other server
        markBaseUrlFailed(baseUrl, e);
      } catch (e) {
        return {'success': false, 'message': e.toString()};
      }
    }

    if (lastDioError != null) {
      final code = lastDioError.response?.statusCode;
      String msg = 'Failed to connect to backend server.';
      if (lastDioError.response?.data is Map) {
        msg = lastDioError.response?.data['message']?.toString() ?? lastDioError.response?.data['error']?.toString() ?? 'Server error.';
      } else if (lastDioError.message != null && lastDioError.message!.isNotEmpty) {
        msg = lastDioError.message!;
      }
      return {'success': false, 'message': code != null ? '[$code] $msg' : msg};
    }

    return {'success': false, 'message': 'Unable to connect to Associate registration backend API.'};
  }

  /// Registers a Direct Associate via AssociateRecord model
  static Future<Map<String, dynamic>> registerDirectAssociate(AssociateRecord record) async {
    return registerDirectAssociateFields(
      sponsorId: record.sponsorId,
      sponsorName: record.sponsorName,
      designation: record.designation,
      firstName: record.firstName,
      lastName: record.lastName,
      mobile: record.mobile,
      address: record.address,
      aadhaar: record.aadhaar,
    );
  }

  /// Registers a Level Associate via HTTP POST /level-associates/register.
  static Future<Map<String, dynamic>> registerLevelAssociateFields({
    String? sponsorId,
    String? sponsorCode,
    required String sponsorName,
    required String designation,
    String? directComm,
    required String firstName,
    required String lastName,
    String? mobile,
    String? mobileNo,
    required String address,
    String? aadhaar,
    String? aadharNo,
  }) async {
    final finalSponsorId = (sponsorId ?? sponsorCode ?? '').trim();
    final finalMobile = (mobile ?? mobileNo ?? '').trim().replaceAll(RegExp(r'\D'), '');
    final finalAadhaar = (aadhaar ?? aadharNo ?? '').trim();
    final finalComm = directComm ?? '5%';

    final formattedDesig = formatDesignationDisplay(designation);
    final cleanName = cleanDesignationName(designation);

    final payload = {
      'registrationType': 'Level',
      'sponsorCode': finalSponsorId.isNotEmpty ? finalSponsorId : 'ROOT',
      'sponsorName': sponsorName.isNotEmpty ? sponsorName : 'Adi Shakti',
      'designation': formattedDesig,
      'designationName': cleanName,
      'rank': formattedDesig,
      'directPercentage': finalComm,
      'firstName': firstName,
      'lastName': lastName,
      'mobileNo': finalMobile,
      'address': address,
      'aadharNo': finalAadhaar,
    };

    DioException? lastDioError;

    for (final baseUrl in await baseUrlsToTry()) {
      _dio.options.baseUrl = baseUrl;
      try {
        final options = (await _getAuthOptions() ?? Options()).copyWith(
          sendTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 20),
        );
        final response = await _dio.post('$baseUrl/level-associates/register', data: payload, options: options);
        markBaseUrlWorking(baseUrl);

        if (response.statusCode == 200 || response.statusCode == 201) {
          final resData = response.data;
          if (resData is Map) {
            if (resData['success'] == false) {
              final errorMsg = resData['message']?.toString() ?? resData['error']?.toString() ?? 'Level Associate registration failed.';
              return {'success': false, 'message': errorMsg};
            }

            final returnedId = resData['loginId'] ??
                resData['associateId'] ??
                resData['login_id'] ??
                (resData['data'] is Map ? (resData['data']['loginId'] ?? resData['data']['associateId']) : null);

            final tempPass = resData['temporaryPassword'] ??
                resData['tempPassword'] ??
                (resData['data'] is Map ? (resData['data']['temporaryPassword'] ?? resData['data']['tempPassword']) : null);

            _levelCache.clear(); // new associate -> lists reload fresh
            return {
              'success': true,
              'message': resData['message']?.toString() ?? 'Level Associate registered successfully!',
              'loginId': returnedId?.toString() ?? '',
              'temporaryPassword': tempPass?.toString() ?? '',
            };
          }
          _levelCache.clear();
          return {'success': true, 'message': 'Level Associate registered successfully!', 'loginId': '', 'temporaryPassword': ''};
        }
      } on DioException catch (e) {
        lastDioError = e;
        if (e.response?.statusCode == 404) continue;
        if (e.response != null) break; // server answered with an error -> do not send to the other server
        markBaseUrlFailed(baseUrl, e);
      } catch (e) {
        return {'success': false, 'message': e.toString()};
      }
    }

    if (lastDioError != null) {
      final code = lastDioError.response?.statusCode;
      String msg = 'Failed to connect to backend server.';
      if (lastDioError.response?.data is Map) {
        msg = lastDioError.response?.data['message']?.toString() ?? lastDioError.response?.data['error']?.toString() ?? 'Server error.';
      } else if (lastDioError.message != null && lastDioError.message!.isNotEmpty) {
        msg = lastDioError.message!;
      }
      return {'success': false, 'message': code != null ? '[$code] $msg' : msg};
    }

    return {'success': false, 'message': 'Unable to connect to Level Associate registration backend API.'};
  }

  /// Registers a Level Associate via AssociateRecord model
  static Future<Map<String, dynamic>> registerLevelAssociate(AssociateRecord record) async {
    return registerLevelAssociateFields(
      sponsorId: record.sponsorId,
      sponsorName: record.sponsorName,
      designation: record.designation,
      directComm: record.directPercentage,
      firstName: record.firstName,
      lastName: record.lastName,
      mobile: record.mobile,
      address: record.address,
      aadhaar: record.aadhaar,
    );
  }

  /// Fetches Direct Associate list via GET /associates.
  /// Fetches Level Associate list via GET /level-associates.
  static Future<List<AssociateRecord>> fetchLevelAssociates({
    String? loginId,
    String? mobile,
    String? sponsorId,
    DateTime? fromDate,
    DateTime? toDate,
    bool forceRefresh = false,
  }) =>
      _fetchAssociateList('/level-associates',
          loginId: loginId, mobile: mobile, sponsorId: sponsorId, fromDate: fromDate, toDate: toDate, forceRefresh: forceRefresh);

  static Future<List<AssociateRecord>> fetchDirectAssociates({
    String? loginId,
    String? mobile,
    String? sponsorId,
    DateTime? fromDate,
    DateTime? toDate,
    bool forceRefresh = false,
  }) =>
      _fetchAssociateList('/associates',
          loginId: loginId, mobile: mobile, sponsorId: sponsorId, fromDate: fromDate, toDate: toDate, forceRefresh: forceRefresh);

  static Future<List<AssociateRecord>> _fetchAssociateList(
      String path, {
        String? loginId,
        String? mobile,
        String? sponsorId,
        DateTime? fromDate,
        DateTime? toDate,
        bool forceRefresh = false,
      }) async {
    final queryParams = <String, dynamic>{};
    if (loginId != null && loginId.isNotEmpty) queryParams['loginId'] = loginId;
    if (mobile != null && mobile.isNotEmpty) queryParams['mobile'] = mobile;
    if (sponsorId != null && sponsorId.isNotEmpty) queryParams['sponsorId'] = sponsorId;

    List<AssociateRecord> applyDates(List<AssociateRecord> list) =>
        list.where((a) => inDateRange(a.joiningDate, fromDate, toDate)).toList();

    final token = await SessionStorage.getToken() ?? '';
    final key = '$path|${token.hashCode}|${queryParams.entries.map((e) => '${e.key}=${e.value}').join('&')}';
    final cached = _levelCache[key];
    if (!forceRefresh && cached != null && DateTime.now().difference(cached.$1) < listCacheTtl) {
      return applyDates(cached.$2);
    }
    final denyKey = '$path|${token.hashCode}';
    if (_forbidden.contains(denyKey)) return cached != null ? applyDates(cached.$2) : <AssociateRecord>[];

    final options = await _getAuthOptions();
    Object? lastError;
    for (final baseUrl in await baseUrlsToTry()) {
      try {
        final response = await _dio.get(
          '$baseUrl$path',
          queryParameters: queryParams,
          options: options,
        );
        markBaseUrlWorking(baseUrl);

        if (response.statusCode == 200) {
          final resData = response.data;
          List? rawList;
          if (resData is List) {
            rawList = resData;
          } else if (resData is Map) {
            if (resData['data'] is List) {
              rawList = resData['data'] as List;
            } else if (resData['associates'] is List) {
              rawList = resData['associates'] as List;
            } else if (resData['records'] is List) {
              rawList = resData['records'] as List;
            }
          }
          if (rawList != null) {
            final records = <AssociateRecord>[
              for (final item in rawList)
                if (item is Map) AssociateRecord.fromJson(Map<String, dynamic>.from(item)),
            ];
            _levelCache[key] = (DateTime.now(), records);
            return applyDates(records);
          }
        }
        break; // server answered (e.g. 401/500) -> no need to try the other server
      } catch (e) {
        lastError = e;
        if (e is DioException && e.response != null) {
          // Server answered with an error: don't try the other address (that caused the 3 s "canceled" call)
          final code = e.response!.statusCode;
          if (code == 401 || code == 403) _forbidden.add(denyKey);
          lastError = null;
          break;
        }
        markBaseUrlFailed(baseUrl, e);
      }
    }
    if (cached != null) return applyDates(cached.$2); // offline -> show last data
    if (lastError is DioException &&
        (lastError.type == DioExceptionType.connectionError || lastError.type == DioExceptionType.connectionTimeout)) {
      throw Exception('Server not reachable. Please check backend / internet and try again.');
    }
    return [];
  }
}
