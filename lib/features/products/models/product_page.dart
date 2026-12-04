import 'product.dart';

typedef ProductQuery = ({
int page,
int size,
String search,
bool? active,
String sortBy,
String direction,
});

class ProductPage {
  const ProductPage({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.first,
    required this.last,
  });

  final List<Product> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool first;
  final bool last;

  factory ProductPage.fromJson(Map<String, dynamic> json) => ProductPage(
    content: (json['content'] as List<dynamic>)
        .map(
          (item) => Product.fromJson(item as Map<String, dynamic>),
    )
        .toList(growable: false),
    page: (json['page'] as num).toInt(),
    size: (json['size'] as num).toInt(),
    totalElements: (json['totalElements'] as num).toInt(),
    totalPages: (json['totalPages'] as num).toInt(),
    first: json['first'] as bool,
    last: json['last'] as bool,
  );
}