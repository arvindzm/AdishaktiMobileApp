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
    Color bg = const Color(0xFF2F7D52);

    final s = status.trim().toLowerCase();
    if (s.contains('pending')) {
      bg = const Color(0xFFB7832F);
    } else if (s.contains('inactive')) {
      bg = const Color(0xFFB4232C);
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
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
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

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
        boxShadow: [BoxShadow(color: AppColors.maroon.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 560;
          return Column(
            children: [
              // Table Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                decoration: const BoxDecoration(gradient: AppColors.heroGradient),
                child: wide
                    ? Row(
                        children: [
                          const SizedBox(width: 44, child: Text('#', style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w900, fontSize: 12))),
                          const Expanded(flex: 3, child: Text('Associate Details', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12))),
                          if (isDownlineView)
                            const Expanded(flex: 3, child: Text('Sponsor Details', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12))),
                          const Expanded(flex: 2, child: Text('Business / Rank', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12))),
                          const SizedBox(width: 75, child: Text('Status', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12))),
                        ],
                      )
                    : const Row(
                        children: [
                          Expanded(child: Text('Associate Details', style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w900, fontSize: 12))),
                          Text('Status', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                        ],
                      ),
              ),

              // Rows
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: members.length,
                separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.line),
                itemBuilder: (context, index) {
                  final member = members[index];
                  return Container(
                    color: index.isOdd ? AppColors.goldSoft.withValues(alpha: 0.45) : Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: wide ? _wideRow(member) : _compactRow(member),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _avatar(AssociateTeamMemberModel m) {
    final name = m.memberName.trim();
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.6)),
      ),
      child: Text(
        name.isEmpty ? '${m.srNo}' : name[0].toUpperCase(),
        style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w900, fontSize: 14),
      ),
    );
  }

  Widget _idRow(AssociateTeamMemberModel member) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.goldSoft,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
          ),
          child: Text(
            member.associateId,
            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: AppColors.maroon),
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
    );
  }

  Widget _wideRow(AssociateTeamMemberModel member) {
    return Row(
      children: [
        // Sr No
        SizedBox(
          width: 44,
          child: Text(
            '${member.srNo}',
            style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.maroon, fontSize: 13),
          ),
        ),

        // Associate ID & Name & Mobile
        Expanded(
          flex: 3,
          child: Row(
            children: [
              _avatar(member),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.memberName,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppColors.text),
                    ),
                    const SizedBox(height: 3),
                    _idRow(member),
                    const SizedBox(height: 3),
                    Text(
                      '${member.mobile} • Joined ${member.joiningDate}',
                      style: const TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                  ],
                ),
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
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.text),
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
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppColors.maroon),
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
    );
  }

  /// Phone layout: same fields stacked so nothing gets squeezed.
  Widget _compactRow(AssociateTeamMemberModel member) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _avatar(member),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '#${member.srNo}  ',
                    style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.gold, fontSize: 12),
                  ),
                  Expanded(
                    child: Text(
                      member.memberName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppColors.text),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _buildStatusBadge(member.status),
                ],
              ),
              const SizedBox(height: 4),
              _idRow(member),
              const SizedBox(height: 4),
              Text(
                '${member.mobile} • Joined ${member.joiningDate}',
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
              if (isDownlineView) ...[
                const SizedBox(height: 2),
                Text(
                  'Sponsor: ${member.sponsorName.isNotEmpty ? member.sponsorName : 'You'}${member.sponsorId.isNotEmpty ? ' (${member.sponsorId})' : ''}',
                  style: const TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w600),
                ),
              ],
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    member.totalBusiness,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppColors.maroon),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      member.rankLevel,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.muted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
