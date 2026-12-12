import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/associate_tree_node_model.dart';
import '../widgets/binary_tree_node_widget.dart';

class AssociateBinaryTreeViewScreen extends StatefulWidget {
  const AssociateBinaryTreeViewScreen({super.key});

  @override
  State<AssociateBinaryTreeViewScreen> createState() => _AssociateBinaryTreeViewScreenState();
}

class _AssociateBinaryTreeViewScreenState extends State<AssociateBinaryTreeViewScreen> {
  late AssociateTreeNodeModel _binaryTreeRoot;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadBinaryData();
  }

  void _loadBinaryData() {
    setState(() {
      _isLoading = true;
      _binaryTreeRoot = AssociateTreeNodeModel.sampleBinaryTreeData;
    });

    Future.delayed(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Card with Left/Right Volume Summary
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.alt_route_outlined, color: AppColors.maroon, size: 22),
                          SizedBox(width: 8),
                          Text(
                            'Binary Genealogy Tree',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.maroon),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded, color: AppColors.maroon),
                        onPressed: _loadBinaryData,
                        tooltip: 'Refresh Tree',
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Binary leg placement visualization with Business Volume (BV) tracking.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 12),

                  // Volume Summary Row
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3F5E78).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF3F5E78).withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('LEFT LEG VOLUME', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF3F5E78))),
                              const SizedBox(height: 2),
                              Text(_binaryTreeRoot.leftBV, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF3F5E78))),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2F7D52).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF2F7D52).withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('RIGHT LEG VOLUME', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF2F7D52))),
                              const SizedBox(height: 2),
                              Text(_binaryTreeRoot.rightBV, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2F7D52))),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Binary Tree View
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: AppColors.maroon),
              ),
            )
          else
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AppColors.maroon.withValues(alpha: 0.12)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: BinaryTreeNodeWidget(
                  node: _binaryTreeRoot,
                  isRoot: true,
                ),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
