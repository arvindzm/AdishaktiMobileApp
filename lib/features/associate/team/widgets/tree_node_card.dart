import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/associate_tree_node_model.dart';

class TreeNodeCard extends StatefulWidget {
  const TreeNodeCard({
    super.key,
    required this.node,
    this.isRoot = false,
  });

  final AssociateTreeNodeModel node;
  final bool isRoot;

  @override
  State<TreeNodeCard> createState() => _TreeNodeCardState();
}

class _TreeNodeCardState extends State<TreeNodeCard> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    final hasChildren = widget.node.children.isNotEmpty;

    return Column(
      children: [
        // Card representation for this node
        Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          constraints: const BoxConstraints(maxWidth: 360),
          decoration: BoxDecoration(
            gradient: widget.isRoot
                ? const LinearGradient(
                    colors: [Color(0xFF3A0A10), Color(0xFF6B0F1A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: widget.isRoot ? null : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.isRoot
                  ? const Color(0xFFC9A24A)
                  : AppColors.maroon.withValues(alpha: 0.2),
              width: widget.isRoot ? 1.8 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: (widget.isRoot ? AppColors.maroon : Colors.black).withValues(alpha: 0.15),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: widget.isRoot ? AppColors.gold : AppColors.maroon.withValues(alpha: 0.12),
                          child: Icon(
                            widget.isRoot ? Icons.stars_rounded : Icons.person_rounded,
                            size: 18,
                            color: widget.isRoot ? AppColors.maroon : AppColors.maroon,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.node.name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: widget.isRoot ? Colors.white : AppColors.text,
                              ),
                            ),
                            Text(
                              widget.node.id.startsWith('ID:') ? widget.node.id : 'ID: ${widget.node.id}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: widget.isRoot ? const Color(0xFFC9A24A) : AppColors.maroon,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: widget.isRoot
                            ? Colors.black.withValues(alpha: 0.3)
                            : (widget.node.status == 'Active' ? const Color(0xFF2F7D52).withValues(alpha: 0.12) : const Color(0xFFB7832F).withValues(alpha: 0.12)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        widget.isRoot ? 'ROOT ASSOCIATE' : 'L${widget.node.level} • ${widget.node.status}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: widget.isRoot ? Colors.white : (widget.node.status == 'Active' ? const Color(0xFF2F7D52) : const Color(0xFFB7832F)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Divider(height: 1, color: Colors.white24),
                const SizedBox(height: 8),
                Text(
                  'Rank: ${widget.node.designation}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: widget.isRoot ? Colors.white70 : AppColors.muted,
                  ),
                ),
                if (hasChildren) ...[
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () => setState(() => _isExpanded = !_isExpanded),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _isExpanded ? 'Hide Downline Team' : 'Show Downline (${widget.node.children.length})',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: widget.isRoot ? Colors.white : AppColors.maroon,
                          ),
                        ),
                        Icon(
                          _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                          size: 16,
                          color: widget.isRoot ? Colors.white : AppColors.maroon,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // Vertical Connecting Line
        if (hasChildren && _isExpanded)
          Container(
            width: 2,
            height: 20,
            color: AppColors.maroon.withValues(alpha: 0.6),
          ),

        // Downline Children Sub-tree
        if (hasChildren && _isExpanded)
          Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Column(
              children: widget.node.children
                  .map((childNode) => TreeNodeCard(node: childNode, isRoot: false))
                  .toList(),
            ),
          ),
      ],
    );
  }
}
