
import 'workforce_assignment.dart';

class WorkforceAssignmentPage {
  const WorkforceAssignmentPage({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.first,
    required this.last,
  });

  final List<WorkforceAssignment> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool first;
  final bool last;

  factory WorkforceAssignmentPage.fromJson(
      Map<String, dynamic> json,
      ) {
    return WorkforceAssignmentPage(
      content: (json['content'] as List<dynamic>? ?? [])
          .map(
            (item) => WorkforceAssignment.fromJson(
          item as Map<String, dynamic>,
        ),
      )
          .toList(),
      page: (json['page'] as num).toInt(),
      size: (json['size'] as num).toInt(),
      totalElements: (json['totalElements'] as num).toInt(),
      totalPages: (json['totalPages'] as num).toInt(),
      first: json['first'] as bool,
      last: json['last'] as bool,
    );
  }
}
