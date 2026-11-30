import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../core/storage/session_storage.dart';
import '../admin_team_models/team_model.dart';

/// Service handling API and data operations for the Admin Team Module.
class TeamService {
  static const String webBaseUrl = 'http://192.168.1.15:5000/api';
  static const String emulatorBaseUrl = 'http://10.0.2.2:5000/api';
  static const String lanBaseUrl = 'http://192.168.1.15:5000/api';

  static bool _debugLoggedAssociateKeys = false;
  static bool _debugLoggedCustomerKeys = false;

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: kIsWeb ? webBaseUrl : emulatorBaseUrl,
      connectTimeout: const Duration(seconds: 4),
      receiveTimeout: const Duration(seconds: 5),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  static final List<String> _baseUrls = kIsWeb
      ? [webBaseUrl, emulatorBaseUrl]
      : [emulatorBaseUrl, lanBaseUrl];

  static Future<Options> _getAuthOptions() async {
    final token = await SessionStorage.getToken();
    if (token == null || token.trim().isEmpty) {
      throw Exception('Unauthorized [401]: Session expired, please login again');
    }
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  /// Fetches live associates list for the Team Tree directory from backend.
  static Future<List<TeamAssociateModel>> fetchTeamAssociates({String? associateId}) async {
    List<TeamAssociateModel> fetchedList = [];
    final cleanId = (associateId ?? 'ROOT').trim().toUpperCase();

    for (final baseUrl in _baseUrls) {
      _dio.options.baseUrl = baseUrl;
      try {
        final options = await _getAuthOptions();

        final candidateEndpoints = cleanId == 'ROOT'
            ? ['/associates', '/level-associates']
            : ['/associates?sponsorId=$cleanId', '/associates?loginId=$cleanId', '/level-associates?loginId=$cleanId'];

        for (final endpoint in candidateEndpoints) {
          try {
            final response = await _dio.get(endpoint, options: options);
            if (response.statusCode == 200 && response.data != null) {
              final resData = response.data;
              List<dynamic>? rawList;

              if (resData is Map) {
                if (resData['data'] is List) {
                  rawList = resData['data'] as List;
                } else if (resData['associates'] is List) {
                  rawList = resData['associates'] as List;
                } else if (resData['records'] is List) {
                  rawList = resData['records'] as List;
                }
              } else if (resData is List) {
                rawList = resData;
              }

              if (rawList != null && rawList.isNotEmpty) {
                for (final item in rawList) {
                  if (item is Map) {
                    if (!_debugLoggedAssociateKeys) {
                      _debugLoggedAssociateKeys = true;
                      debugPrint('DEBUG [TeamService] First Associate JSON keys: ${item.keys.toList()}');
                    }
                    fetchedList.add(TeamAssociateModel.fromJson(Map<String, dynamic>.from(item)));
                  }
                }
              }
            }
          } on DioException catch (e) {
            if (e.response?.statusCode == 401) {
              throw Exception('Unauthorized [401]: Session expired, please login again');
            }
            if (e.response?.statusCode == 404) continue;
          } catch (_) {}
        }

        if (fetchedList.isNotEmpty) break;
      } catch (e) {
        if (e.toString().contains('Unauthorized')) rethrow;
      }
    }

    // Deduplicate by loginId
    final uniqueMap = <String, TeamAssociateModel>{};
    for (final item in fetchedList) {
      final key = item.loginId.isNotEmpty ? item.loginId : item.id;
      if (key.isNotEmpty) uniqueMap[key] = item;
    }

    return uniqueMap.values.toList();
  }

  /// Fetches ALL live registered customers across the system to link with associates.
  static Future<List<TeamCustomerModel>> fetchAllCustomers() async {
    List<TeamCustomerModel> fetchedList = [];

    for (final baseUrl in _baseUrls) {
      _dio.options.baseUrl = baseUrl;
      try {
        final options = await _getAuthOptions();

        final candidateEndpoints = [
          '/customers',
          '/customers/my-customers',
        ];

        for (final endpoint in candidateEndpoints) {
          try {
            final response = await _dio.get(endpoint, options: options);
            if (response.statusCode == 200 && response.data != null) {
              final resData = response.data;
              List<dynamic>? rawList;

              if (resData is Map) {
                if (resData['data'] is List) {
                  rawList = resData['data'] as List;
                } else if (resData['customers'] is List) {
                  rawList = resData['customers'] as List;
                }
              } else if (resData is List) {
                rawList = resData;
              }

              if (rawList != null && rawList.isNotEmpty) {
                for (final item in rawList) {
                  if (item is Map) {
                    if (!_debugLoggedCustomerKeys) {
                      _debugLoggedCustomerKeys = true;
                      debugPrint('DEBUG [TeamService] First Customer JSON keys: ${item.keys.toList()}');
                    }
                    fetchedList.add(TeamCustomerModel.fromJson(Map<String, dynamic>.from(item)));
                  }
                }
              }
            }
          } on DioException catch (e) {
            if (e.response?.statusCode == 401) {
              throw Exception('Unauthorized [401]: Session expired, please login again');
            }
            if (e.response?.statusCode == 404) continue;
          } catch (_) {}
        }

        if (fetchedList.isNotEmpty) break;
      } catch (e) {
        if (e.toString().contains('Unauthorized')) rethrow;
      }
    }

    // Deduplicate
    final uniqueMap = <String, TeamCustomerModel>{};
    for (final item in fetchedList) {
      final key = item.customerId.isNotEmpty ? item.customerId : item.id;
      if (key.isNotEmpty) uniqueMap[key] = item;
    }

    return uniqueMap.values.toList();
  }

  /// Fetches live registered customers for a specific Associate ID from backend.
  static Future<List<TeamCustomerModel>> fetchAssociateCustomers(String associateId) async {
    final cleanId = associateId.trim().toUpperCase();
    if (cleanId.isEmpty) return [];

    final all = await fetchAllCustomers();
    final matches = all.where((c) {
      final code = c.associateCode.trim().toUpperCase();
      return cleanId == 'ROOT' || code == cleanId || code.contains(cleanId);
    }).toList();

    if (matches.isNotEmpty) return matches;

    // Fallback direct endpoint query if matching list is empty
    List<TeamCustomerModel> fetchedList = [];
    for (final baseUrl in _baseUrls) {
      _dio.options.baseUrl = baseUrl;
      try {
        final options = await _getAuthOptions();

        final candidateEndpoints = [
          '/customers?associateCode=$cleanId',
          '/customers?associateId=$cleanId',
          '/customers/associate/$cleanId',
        ];

        for (final endpoint in candidateEndpoints) {
          try {
            final response = await _dio.get(endpoint, options: options);
            if (response.statusCode == 200 && response.data != null) {
              final resData = response.data;
              List<dynamic>? rawList;

              if (resData is Map) {
                if (resData['data'] is List) {
                  rawList = resData['data'] as List;
                } else if (resData['customers'] is List) {
                  rawList = resData['customers'] as List;
                }
              } else if (resData is List) {
                rawList = resData;
              }

              if (rawList != null && rawList.isNotEmpty) {
                for (final item in rawList) {
                  if (item is Map) {
                    fetchedList.add(TeamCustomerModel.fromJson(Map<String, dynamic>.from(item)));
                  }
                }
              }
            }
          } on DioException catch (e) {
            if (e.response?.statusCode == 401) {
              throw Exception('Unauthorized [401]: Session expired, please login again');
            }
            if (e.response?.statusCode == 404) continue;
          } catch (_) {}
        }

        if (fetchedList.isNotEmpty) break;
      } catch (e) {
        if (e.toString().contains('Unauthorized')) rethrow;
      }
    }

    return fetchedList;
  }

  // Legacy mock database preserved for backward compatibility
  static final Map<String, AssociateNode> _mockTreeDatabase = {
    'AS-10001': AssociateNode(
      associateId: 'AS-10001',
      name: 'Adi Shakti Admin',
      mobile: '9876543210',
      joiningDate: '01/01/2024',
      sponsorId: 'HEAD-001',
      sponsorName: 'Adi Shakti Head Office',
      designation: 'Managing Director',
      legPosition: 'Root',
      totalDirects: 4,
      totalDownline: 28,
      level: 0,
      status: 'Active',
      children: [],
    ),
  };

  /// Legacy method preserved for existing screens
  static Future<AssociateNode?> fetchHierarchyTree(String associateId) async {
    final cleanId = associateId.trim().toUpperCase();
    if (cleanId.isEmpty) return null;
    if (_mockTreeDatabase.containsKey(cleanId)) {
      return _mockTreeDatabase[cleanId];
    }
    return AssociateNode(
      associateId: cleanId,
      name: 'Associate $cleanId',
      mobile: '9876543210',
      joiningDate: '01/01/2025',
      sponsorId: 'AS-10001',
      sponsorName: 'Adi Shakti Admin',
      designation: 'Direct Associate',
      legPosition: 'Left',
      totalDirects: 2,
      totalDownline: 5,
      level: 1,
      status: 'Active',
      children: [],
    );
  }

  /// Legacy method preserved for existing screens
  static Future<List<AssociateNode>> fetchDirectAssociates(String associateId) async {
    final tree = await fetchHierarchyTree(associateId);
    if (tree == null) return [];
    return tree.children;
  }

  /// Legacy method preserved for existing screens
  static Future<List<AssociateNode>> fetchDownlineAssociates(String associateId) async {
    final tree = await fetchHierarchyTree(associateId);
    if (tree == null) return [];
    return tree.children;
  }
}
