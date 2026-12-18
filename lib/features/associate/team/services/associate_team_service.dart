import 'package:dio/dio.dart' show DioException;
import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../admin_associate_models/associate_model.dart';
import '../../../../admin_associate_services/associate_service.dart';
import '../../../../core/storage/session_storage.dart';
import '../../common/associate_api.dart';
import '../models/associate_team_member_model.dart';

/// Associate ki team (Direct + Downline) – backend ki /associates aur /level-associates list se.
/// Sponsor ID se pata chalta hai kaun kiske neeche hai.
class AssociateTeamService {
  /// One shared request: callers that ask at the same time (dashboard level, team, bookings)
  /// wait for the SAME network call instead of each firing their own.
  static Future<List<AssociateRecord>>? _inFlight;

  static Future<List<AssociateRecord>> _everyone({bool force = false}) {
    final running = _inFlight;
    if (running != null && !force) return running;
    final f = _fetchEveryone(force: force);
    _inFlight = f;
    f.whenComplete(() {
      if (identical(_inFlight, f)) _inFlight = null;
    }).ignore();
    return f;
  }

  static Future<List<AssociateRecord>> _fetchEveryone({bool force = false}) async {
    // Associate login: GET /associates (admin list) is always 403 for them -> only /level-associates.
    final associateLogin = ((await SessionStorage.getRole()) ?? '').toLowerCase().contains('associate');
    final lists = await Future.wait([
      if (!associateLogin) AssociateService.fetchDirectAssociates(forceRefresh: force),
      AssociateService.fetchLevelAssociates(forceRefresh: force).catchError((_) => <AssociateRecord>[]),
    ]);
    final seen = <String>{};
    return [
      for (final l in lists)
        for (final a in l)
          if (a.loginId.trim().isNotEmpty && seen.add(a.loginId.trim().toUpperCase())) a,
    ];
  }

  static String _key(String s) => s.trim().toUpperCase();

  /// Sab associates (direct + level), duplicate hata ke – tree banane ke kaam aata hai.
  static Future<List<AssociateRecord>> everyone({bool force = false}) => _everyone(force: force);

  static AssociateTeamMemberModel _toMember(AssociateRecord a, int sr) => AssociateTeamMemberModel(
        srNo: sr,
        associateId: a.loginId,
        memberName: a.fullName,
        sponsorId: a.sponsorId,
        sponsorName: a.sponsorName,
        joiningDate: a.joiningDate,
        mobile: a.mobile,
        rankLevel: a.designation,
        totalBusiness: a.networkBusiness,
        status: a.status,
        placementLeg: '-',
      );

  /// JSON row from /associates/team/* -> member (many field names understood).
  static AssociateTeamMemberModel _fromApi(Map<String, dynamic> j, int sr) {
    final p = AssociateApi.pick;
    final first = p(j, ['firstName']);
    final last = p(j, ['lastName']);
    final full = '$first $last'.trim();
    final business = p(j, ['totalBusiness', 'networkBusiness', 'business', 'selfBusiness']);
    return AssociateTeamMemberModel(
      srNo: sr,
      associateId: p(j, ['loginId', 'associateCode', 'associateId', 'code', 'memberId']),
      memberName: p(j, ['fullName', 'name', 'associateName', 'memberName'], full),
      sponsorId: p(j, ['sponsorId', 'sponsorCode', 'sponsor.loginId', 'sponsor.associateCode']),
      sponsorName: p(j, ['sponsorName', 'sponsor.fullName', 'sponsor.name']),
      joiningDate: AssociateApi.niceDate(p(j, ['joiningDate', 'dateOfJoining', 'createdAt', 'date'])),
      mobile: p(j, ['mobile', 'mobileNo', 'phone', 'contactNo']),
      rankLevel: p(j, ['designation', 'rankLevel', 'rank', 'level'], 'Associate'),
      totalBusiness: business.isEmpty ? '₹ 0' : AssociateApi.rupees(business),
      status: p(j, ['status'], 'Active'),
      placementLeg: p(j, ['placementLeg', 'leg', 'position'], '-'),
    );
  }

  /// GET a real team route. null = route failed (caller then uses the old list-based logic).
  static Future<List<AssociateTeamMemberModel>?> _fromRoute(String path) async {
    try {
      final rows = AssociateApi.listOf(await AssociateApi.get(path));
      return [for (var i = 0; i < rows.length; i++) _fromApi(rows[i], i + 1)];
    } catch (e) {
      debugPrint('[ASSOCIATE] $path failed, using /associates list instead: $e');
      return null;
    }
  }

  /// Mere direct members (jinka sponsor main hoon). Error aaye to khali list.
  /// 1) GET /associates/team/direct  2) /associates + /level-associates sponsor match.
  static Future<List<AssociateTeamMemberModel>> fetchDirect({bool force = false}) async {
    final real = await _fromRoute(AssociateEndpoints.teamDirect);
    if (real != null) return real;
    try {
      final me = _key((await SessionStorage.getUserId()) ?? '');
      final all = await _everyone(force: force);
      final mine = all.where((a) => _key(a.sponsorId) == me).toList();
      return [for (var i = 0; i < mine.length; i++) _toMember(mine[i], i + 1)];
    } catch (e) {
      debugPrint('[ASSOCIATE] direct team API failed: $e');
      return const [];
    }
  }

  /// Meri poori downline (direct + unke neeche sab). Error aaye to khali list.
  /// 1) GET /associates/team/downline  2) sponsor tree walk over the associate lists.
  static Future<List<AssociateTeamMemberModel>> fetchDownline({bool force = false}) async {
    final real = await _fromRoute(AssociateEndpoints.teamDownline);
    if (real != null) return real;
    try {
      final me = _key((await SessionStorage.getUserId()) ?? '');
      final all = await _everyone(force: force);
      final bySponsor = <String, List<AssociateRecord>>{};
      for (final a in all) {
        bySponsor.putIfAbsent(_key(a.sponsorId), () => []).add(a);
      }
      final out = <AssociateRecord>[];
      final visited = <String>{me};
      final queue = <String>[me];
      while (queue.isNotEmpty) {
        final cur = queue.removeAt(0);
        for (final child in bySponsor[cur] ?? const <AssociateRecord>[]) {
          final id = _key(child.loginId);
          if (visited.add(id)) {
            out.add(child);
            queue.add(id);
          }
        }
      }
      return [for (var i = 0; i < out.length; i++) _toMember(out[i], i + 1)];
    } catch (e) {
      debugPrint('[ASSOCIATE] downline API failed: $e');
      return const [];
    }
  }

  /// Register a new member under me.
  /// 1) POST /associates/team/register  2) if that route fails: the admin registration API (as before).
  static Future<Map<String, dynamic>> register({
    required String sponsorId,
    required String sponsorName,
    required String designation,
    required String firstName,
    required String lastName,
    required String mobile,
    required String address,
    required String aadhaar,
  }) async {
    try {
      final res = await AssociateApi.post(AssociateEndpoints.teamRegister, {
        'sponsorId': sponsorId,
        'sponsorCode': sponsorId,
        'sponsorName': sponsorName,
        'designation': designation,
        'firstName': firstName,
        'lastName': lastName,
        'fullName': '$firstName $lastName'.trim(),
        'mobile': mobile,
        'address': address,
        'aadhaar': aadhaar,
        'aadharNumber': aadhaar,
      });
      final o = AssociateApi.objectOf(res);
      final p = AssociateApi.pick;
      final msg = res is Map ? (res['message'] ?? '').toString() : '';
      final loginId = p(o, ['loginId', 'associateCode', 'associate.loginId', 'associate.associateCode', 'user.loginId']);
      final tempPass = p(o, ['temporaryPassword', 'tempPassword', 'password', 'associate.temporaryPassword']);
      return {
        'success': true,
        'message': msg.isNotEmpty ? msg : 'Associate registered successfully!',
        if (loginId.isNotEmpty) 'loginId': loginId,
        if (tempPass.isNotEmpty) 'temporaryPassword': tempPass,
      };
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      // 400/409/422 = server checked the data and said no -> show its message (don't register twice elsewhere)
      if (code == 400 || code == 409 || code == 422) {
        return {'success': false, 'message': AssociateApi.errorText(e, 'Registration failed. Please check the details.')};
      }
      debugPrint('[ASSOCIATE] team register route failed ($code), using admin registration: $e');
    } catch (e) {
      debugPrint('[ASSOCIATE] team register route failed, using admin registration: $e');
    }
    return AssociateService.registerDirectAssociateFields(
      sponsorId: sponsorId,
      sponsorName: sponsorName,
      designation: designation,
      firstName: firstName,
      lastName: lastName,
      mobile: mobile,
      address: address,
      aadhaar: aadhaar,
    );
  }
}
