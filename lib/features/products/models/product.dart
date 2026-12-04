class Product {
  const Product({
    required this.id,
    required this.productCode,
    required this.productName,
    required this.description,
    required this.unitOfMeasurement,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String productCode;
  final String productName;
  final String? description;
  final String unitOfMeasurement;
  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: (json['id'] as num).toInt(),
    productCode: json['productCode'] as String,
    productName: json['productName'] as String,
    description: json['description'] as String?,
    unitOfMeasurement: json['unitOfMeasurement'] as String,
    active: json['active'] as bool,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );
}