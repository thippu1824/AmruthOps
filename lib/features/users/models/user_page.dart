import 'app_user.dart';

typedef UserQuery = ({
  int page,
  int size,
  String search,
  String? role,
  bool? active,
  String sortBy,
  String direction,
});

class UserPage {
  const UserPage({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.first,
    required this.last,
  });

  final List<AppUser> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool first;
  final bool last;

  factory UserPage.fromJson(Map<String, dynamic> json) => UserPage(
    content: (json['content'] as List<dynamic>)
        .map((item) => AppUser.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    page: (json['page'] as num).toInt(),
    size: (json['size'] as num).toInt(),
    totalElements: (json['totalElements'] as num).toInt(),
    totalPages: (json['totalPages'] as num).toInt(),
    first: json['first'] as bool,
    last: json['last'] as bool,
  );
}
