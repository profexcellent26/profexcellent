import 'package:profexcellent/features/parent/models/child_model.dart';

class ParentDashboardModel {
  const ParentDashboardModel({
    required this.parentName,
    required this.parentAvatarInitials,
    required this.children,
  });

  final String parentName;
  final String parentAvatarInitials;
  final List<ChildSummary> children;

  factory ParentDashboardModel.fromJson(Map<String, dynamic> j) {
    final p = j['parent'];
    String pn = '';
    String pi = '?';
    if (p is Map) {
      pn = '${p['name'] ?? ''}'.trim();
      pi = '${p['avatar_initials'] ?? '?'}'.trim();
    }
    List<ChildSummary> ch = [];
    final raw = j['children'];
    if (raw is List) {
      ch = raw
          .whereType<Map>()
          .map((e) => ChildSummary.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return ParentDashboardModel(
      parentName: pn,
      parentAvatarInitials: pi.isEmpty ? '?' : pi,
      children: ch,
    );
  }
}
