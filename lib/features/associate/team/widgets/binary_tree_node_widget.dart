import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/associate_tree_node_model.dart';

class BinaryTreeNodeWidget extends StatelessWidget {
  const BinaryTreeNodeWidget({
    super.key,
    required this.node,
    this.isRoot = false,
  });

  final AssociateTreeNodeModel node;
  final bool isRoot;

  Widget _buildNodeBox(BuildContext context, AssociateTreeNodeModel n, {bool isRoot = false}) {
    if (n.isVacant) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF6F0),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.3), width: 1.5),
        ),
        child: Column(
          children: [
            Icon(Icons.add_circle_outline_rounded, size: 22, color: Colors.grey.shade400),
            const SizedBox(height: 4),
            Text(
              n.name,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade600),
            ),
            Text(
              n.designation,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 9.5, color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: isRoot
            ? const LinearGradient(
                colors: [Color(0xFF3A0A10), Color(0xFF6B0F1A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isRoot ? null : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isRoot ? const Color(0xFFC9A24A) : AppColors.maroon.withValues(alpha: 0.25),
          width: isRoot ? 1.8 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: (isRoot ? AppColors.maroon : Colors.black).withValues(alpha: 0.15),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isRoot ? Icons.stars_rounded : Icons.person_rounded,
                size: 16,
                color: isRoot ? const Color(0xFFC9A24A) : AppColors.maroon,
              ),
              const SizedBox(width: 4),
              Text(
                n.name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: isRoot ? Colors.white : AppColors.text,
                ),
              ),
            ],
          ),
          if (n.id.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              n.id,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isRoot ? const Color(0xFFC9A24A) : AppColors.maroon,
              ),
            ),
          ],
          const SizedBox(height: 2),
          Text(
            n.designation,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: isRoot ? Colors.white70 : AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Root Node
        _buildNodeBox(context, node, isRoot: isRoot),
        const SizedBox(height: 12),

        // Connecting lines down to Left & Right legs
        if (node.leftChild != null || node.rightChild != null) ...[
          Container(width: 2, height: 16, color: AppColors.maroon),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Left Leg Column
              Expanded(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3F5E78).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text('LEFT LEG', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF3F5E78))),
                    ),
                    const SizedBox(height: 6),
                    if (node.leftChild != null)
                      _buildNodeBox(context, node.leftChild!)
                    else
                      _buildNodeBox(
                        context,
                        const AssociateTreeNodeModel(id: '', name: 'VACANT', designation: 'Available Position', status: 'Vacant'),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Right Leg Column
              Expanded(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2F7D52).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text('RIGHT LEG', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF2F7D52))),
                    ),
                    const SizedBox(height: 6),
                    if (node.rightChild != null)
                      _buildNodeBox(context, node.rightChild!)
                    else
                      _buildNodeBox(
                        context,
                        const AssociateTreeNodeModel(id: '', name: 'VACANT', designation: 'Available Position', status: 'Vacant'),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
