import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show ValueNotifier, debugPrint;
import 'package:image_picker/image_picker.dart';
import '../../../../core/storage/session_storage.dart';
import '../models/associate_kyc_model.dart';

class AssociateKycService {
  static String get baseUrl => 'http://192.168.1.4:5001/api';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Accept': 'application/json'},
    ),
  );

  /// Latest KYC of the logged-in associate. Dashboard banner + profile sheet listen to this,
  /// so the banner hides as soon as KYC is submitted.
  static final ValueNotifier<AssociateKycModel?> current = ValueNotifier<AssociateKycModel?>(null);

  /// Profile photo (full URL) per login ID (uppercase), filled from the KYC answer.
  /// Top bar / profile sheet avatars listen to this and fall back to initials.
  static final ValueNotifier<Map<String, String>> photos = ValueNotifier<Map<String, String>>(const {});

  static const _photoKeys = [
    'profilePictureUrl', 'profilePic', 'profilePhoto', 'profileImage', 'profile_pic', 'profile_photo',
    'photo', 'photoUrl', 'avatar', 'avatarUrl',
  ];

  /// A file value: "uploads/x.jpg" or {url|path|filePath|secure_url|location: ..}
  static String _fileOf(dynamic v) {
    if (v is String) {
      final t = v.trim();
      if (t.isEmpty || t == 'null' || !(t.contains('/') || t.contains('\\') || t.contains('.'))) return '';
      return t;
    }
    if (v is Map) {
      for (final k in ['url', 'secure_url', 'fileUrl', 'path', 'filePath', 'location', 'src', 'filename']) {
        final s = _fileOf(v[k]);
        if (s.isNotEmpty) return s;
      }
    }
    return '';
  }

  /// Finds the profile photo anywhere in the KYC answer (also inside kycDocuments / documents lists).
  static String _photoPath(dynamic d, [int depth = 0]) {
    if (depth > 5) return '';
    if (d is Map) {
      for (final k in _photoKeys) {
        final s = _fileOf(d[k]);
        if (s.isNotEmpty) return s;
      }
      for (final v in d.values) {
        if (v is Map || v is List) {
          final s = _photoPath(v, depth + 1);
          if (s.isNotEmpty) return s;
        }
      }
    } else if (d is List) {
      for (final e in d) {
        if (e is Map) {
          final type = '${e['type'] ?? e['name'] ?? e['docType'] ?? e['documentType'] ?? e['fieldname'] ?? ''}'.toLowerCase();
          if (type.contains('profile') || type.contains('photo')) {
            final s = _fileOf(e);
            if (s.isNotEmpty) return s;
          }
          final s = _photoPath(e, depth + 1);
          if (s.isNotEmpty) return s;
        }
      }
    }
    return '';
  }

  /// Server path -> full URL on the backend (http://192.168.1.4:5001/uploads/..).
  static String photoUrl(String raw) {
    var s = raw.trim().replaceAll('\\', '/');
    if (s.isEmpty) return '';
    final origin = baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
    if (s.startsWith('data:')) return s;
    if (s.startsWith('http://') || s.startsWith('https://')) {
      final u = Uri.tryParse(s);
      if (u != null && (u.host == 'localhost' || u.host == '127.0.0.1' || u.host == '10.0.2.2')) {
        final o = Uri.parse(origin);
        return u.replace(host: o.host, port: o.port).toString();
      }
      return s;
    }
    if (s.startsWith('//')) return 'http:$s';
    if (s.startsWith('./')) s = s.substring(2);
    if (s.startsWith('public/')) s = s.substring(7);
    if (!s.contains('/')) s = 'uploads/$s';
    if (!s.startsWith('/')) s = '/$s';
    return '$origin$s';
  }

  static void _savePhoto(String userId, dynamic resData) {
    final key = userId.trim().toUpperCase();
    if (key.isEmpty) return;
    final url = photoUrl(_photoPath(resData));
    if (url.isEmpty && !photos.value.containsKey(key)) return;
    photos.value = {...photos.value, key: url};
  }

  static Future<Options> _getAuthOptions() async {
    final token = await SessionStorage.getToken();
    if (token == null || token.trim().isEmpty) {
      throw Exception('Unauthorized [401]: JWT session token is missing. Please log in again.');
    }
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  /// Flattens {data:{...}} / {kyc:{...}} / {associate:{kycDocuments:{..}, bankDetails:{..}}} into one map.
  static Map<String, dynamic> _flatten(dynamic resData) {
    final out = <String, dynamic>{};
    void merge(dynamic m) {
      if (m is! Map) return;
      final map = Map<String, dynamic>.from(m);
      map.forEach((k, v) {
        if (v is! Map && v is! List && v != null && v.toString().trim().isNotEmpty) {
          out.putIfAbsent(k, () => v);
        }
      });
      for (final k in ['data', 'kyc', 'associate', 'user', 'kycDocuments', 'kycDetails', 'documents', 'bankDetails', 'personalDetails', 'documentDetails']) {
        if (map[k] is Map) merge(map[k]);
      }
    }

    merge(resData);
    return out;
  }

  /// Fetches Associate KYC details and verification status.
  static Future<AssociateKycModel> fetchKycDetails() async {
    final userId = await SessionStorage.getUserId();
    if (userId == null || userId.isEmpty) {
      throw Exception('User session missing: Unable to retrieve Associate Login ID.');
    }

    final options = await _getAuthOptions();

    // GET /associates/me/kyc exists on the backend; '/associates/kyc' and '/kyc/details' are 404 (checked 17 Dec)
    final candidateEndpoints = [
      '/associates/me/kyc',
      '/associates/kyc/$userId',
    ];

    for (final endpoint in candidateEndpoints) {
      try {
        final response = await _dio.get(endpoint, options: options);
        if (response.statusCode == 200) {
          _savePhoto(userId, response.data);
          final dataMap = _flatten(response.data);
          if (dataMap.isNotEmpty) {
            final kyc = AssociateKycModel.fromJson(dataMap);
            final fixed = kyc.loginId.isEmpty ? kyc.copyWith(loginId: userId) : kyc;
            current.value = fixed;
            return fixed;
          }
        }
      } on DioException catch (e) {
        if (e.response?.statusCode == 404) continue;
      } catch (_) {}
    }

    // Default KYC state if not yet uploaded on server
    final empty = AssociateKycModel(
      loginId: userId,
      aadhaarStatus: 'Not Uploaded',
      panStatus: 'Not Uploaded',
      bankStatus: 'Not Uploaded',
      kycOverallStatus: 'Not Uploaded',
    );
    current.value = empty;
    return empty;
  }

  /// Text fields sent with the same names the web portal form uses (plus the older app names).
  static Map<String, dynamic> _textFields(AssociateKycModel k) => {
        'loginId': k.loginId,
        'associateId': k.loginId,
        'firstName': k.firstName,
        'lastName': k.lastName,
        'mobile': k.mobile,
        'email': k.email,
        'relation': k.relation,
        'fatherName': k.fatherName,
        'address': k.address,
        'accountNo': k.accountNumber,
        'accountNumber': k.accountNumber,
        'bankName': k.bankName,
        'bankBranch': k.bankBranch,
        'ifsc': k.ifsc,
        'ifscCode': k.ifsc,
        'aadharNumber': k.aadhaarNo,
        'aadharNo': k.aadhaarNo,
        'aadhaarNo': k.aadhaarNo,
        'panNumber': k.panNo,
        'panNo': k.panNo,
      };

  static String _mime(String name) {
    final n = name.toLowerCase();
    if (n.endsWith('.png')) return 'image/png';
    if (n.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  /// Submits KYC details + images (multipart). Works on web too (uses bytes, not dart:io File).
  /// [documentFiles] keys: aadharFront, aadharBack, panImage, profilePic, signature.
  static Future<Map<String, dynamic>> submitKycDocuments({
    required AssociateKycModel kyc,
    required Map<String, XFile?> documentFiles,
  }) async {
    try {
      final options = await _getAuthOptions();
      final userId = await SessionStorage.getUserId() ?? kyc.loginId;

      // read every picked image once
      final files = <String, ({List<int> bytes, String name})>{};
      for (final e in documentFiles.entries) {
        final f = e.value;
        if (f == null) continue;
        final name = f.name.isNotEmpty ? f.name : '${e.key}.jpg';
        files[e.key] = (bytes: await f.readAsBytes(), name: name);
      }

      // FormData can be sent only once, so build a fresh one for every try.
      // snakeNames = older app field names (aadhar_front ...), used only if the server rejects the camelCase ones.
      FormData build({bool snakeNames = false}) {
        final fd = FormData();
        _textFields(kyc.copyWith(loginId: userId)).forEach((k, v) {
          fd.fields.add(MapEntry(k, (v ?? '').toString()));
        });
        const snake = {'aadharFront': 'aadhar_front', 'aadharBack': 'aadhar_back', 'panImage': 'pan_image', 'profilePic': 'profile_pic', 'signature': 'signature'};
        files.forEach((key, f) {
          final parts = _mime(f.name).split('/');
          fd.files.add(MapEntry(
            snakeNames ? (snake[key] ?? key) : key,
            MultipartFile.fromBytes(f.bytes, filename: f.name, contentType: DioMediaType(parts[0], parts[1])),
          ));
        });
        return fd;
      }

      // Same route family as the working GET /associates/me/kyc first, then the older guesses.
      final attempts = <({String method, String path})>[
        (method: 'PUT', path: '/associates/me/kyc'),
        (method: 'POST', path: '/associates/me/kyc'),
        (method: 'POST', path: '/associates/kyc'),
        (method: 'POST', path: '/associates/$userId/kyc'),
      ];

      DioException? lastDioError;
      for (final a in attempts) {
        for (final snakeNames in [false, true]) {
          try {
            final response = await _dio.request(
              a.path,
              data: build(snakeNames: snakeNames),
              options: options.copyWith(method: a.method),
            );
            debugPrint('[KYC] ${a.method} ${a.path} -> ${response.statusCode}');
            if (response.statusCode == 200 || response.statusCode == 201) {
              final resData = response.data;
              if (resData is Map && resData['success'] == false) {
                return {'success': false, 'message': resData['message']?.toString() ?? 'KYC submission failed.'};
              }
              final msg = resData is Map ? resData['message']?.toString() : null;
              fetchKycDetails().then((_) {}, onError: (_) {}); // refresh photo + status after save
              return {'success': true, 'message': msg ?? 'KYC details updated successfully.'};
            }
          } on DioException catch (e) {
            lastDioError = e;
            final code = e.response?.statusCode;
            debugPrint('[KYC] ${a.method} ${a.path} -> $code');
            final body = e.response?.data?.toString().toLowerCase() ?? '';
            // multer "Unexpected field" = wrong file field names -> retry same route with the other names
            if (!snakeNames && body.contains('unexpected field')) continue;
            if (code == 404 || code == 405) break; // route not on server -> next route
            if (code == 400 || code == 401 || code == 403 || code == 413 || code == 422) {
              // the route exists but refused: show the server's message
              final d = e.response?.data;
              final m = d is Map ? (d['message'] ?? d['error'])?.toString() : null;
              return {'success': false, 'message': m ?? 'Server refused the KYC update ($code).'};
            }
            break;
          } catch (_) {
            break;
          }
        }
      }

      if (lastDioError != null && lastDioError.response?.data is Map) {
        final d = lastDioError.response?.data as Map;
        final errorMsg = (d['message'] ?? d['error'])?.toString();
        if (errorMsg != null && errorMsg.isNotEmpty) {
          return {'success': false, 'message': errorMsg};
        }
      }

      return {
        'success': false,
        'message': 'KYC could not be submitted. Server did not accept the request, please try again later.',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
