import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/associate_team_member_model.dart';

class TeamDataTable extends StatelessWidget {
  const TeamDataTable({
    super.key,
    required this.members,
    required this.isDownlineView,
  });

  final List<AssociateTeamMemberModel> members;
  final bool isDownlineView;

  Widget _buildStatusBadge(String status) {
    Color bg = const Color(0xFF16A34A);

    final s = status.trim().toLowerCase();
    if (s.contains('pending')) {
      bg = const Color(0xFFD97706);
    } else if (s.contains('inactive')) {
      bg = const Color(0xFFDC2626);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bg.withValues(alpha: 0.4)),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: bg,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          children: [
            Icon(Icons.group_off_outlined, size: 54, color: AppColors.maroon.withValues(alpha: 0.4)),
            const SizedBox(height: 12),
            const Text(
              'No Associate Records Found',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.maroon),
            ),
            const SizedBox(height: 6),
            const Text(
              'No team members match the search query or filter criteria.',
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
    if (members.isEmpty) {
      return _buildEmptyState();
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
      ),
      child: Column(
        children: [
          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: const BoxDecoration(
              color: Color(0xFF380808),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                const SizedBox(width: 32, child: Text('#', style: TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold, fontSize: 12))),
                const Expanded(flex: 3, child: Text('Associate Details', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                if (isDownlineView)
                  const Expanded(flex: 3, child: Text('Sponsor Details', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                const Expanded(flex: 2, child: Text('Business / Rank', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                const SizedBox(width: 75, child: Text('Status', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
              ],
            ),
          ),

          // ListView Rows
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: members.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final member = members[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    // Sr No
                    SizedBox(
                      width: 32,
                      child: Text(
                        '${member.srNo}',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon, fontSize: 13),
                      ),
                    ),

                    // Associate ID & Name & Mobile
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member.memberName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.text),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.cream,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
                                ),
                                child: Text(
                                  member.associateId,
                                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.maroon),
                                ),
                              ),
                              if (!isDownlineView) ...[
                                const SizedBox(width: 6),
                                Text(
                                  '(${member.placementLeg})',
                                  style: const TextStyle(fontSize: 10.5, color: AppColors.muted, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${member.mobile} • Joined ${member.joiningDate}',
                            style: const TextStyle(fontSize: 11, color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),

                    // Sponsor Info (Downline view)
                    if (isDownlineView)
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              member.sponsorName.isNotEmpty ? member.sponsorName : 'You',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.text),
                            ),
                            if (member.sponsorId.isNotEmpty)
                              Text(
                                'ID: ${member.sponsorId}',
                                style: const TextStyle(fontSize: 11, color: AppColors.muted),
                              ),
                          ],
                        ),
                      ),

                    // Business & Rank
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member.totalBusiness,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.maroon),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            member.rankLevel,
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),

                    // Status Badge
                    SizedBox(
                      width: 75,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: _buildStatusBadge(member.status),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
