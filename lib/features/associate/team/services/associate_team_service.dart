import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../admin_associate_models/associate_model.dart';
import '../../../../admin_associate_services/associate_service.dart';
import '../../../../core/storage/session_storage.dart';
import '../models/associate_team_member_model.dart';

/// Associate ki team (Direct + Downline) – backend ki /associates aur /level-associates list se.
/// Sponsor ID se pata chalta hai kaun kiske neeche hai.
class AssociateTeamService {
  static Future<List<AssociateRecord>> _everyone({bool force = false}) async {
    final lists = await Future.wait([
      AssociateService.fetchDirectAssociates(forceRefresh: force),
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

  /// Mere direct members (jinka sponsor main hoon). Error aaye to khali list.
  static Future<List<AssociateTeamMemberModel>> fetchDirect({bool force = false}) async {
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
  static Future<List<AssociateTeamMemberModel>> fetchDownline({bool force = false}) async {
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
}
