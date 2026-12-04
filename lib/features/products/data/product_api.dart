import 'package:dio/dio.dart';

import '../models/product.dart';
import '../models/product_page.dart';

class ProductApi {
  ProductApi(this._dio);

  final Dio _dio;

  Future<ProductPage> list(ProductQuery query) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/products',
      queryParameters: {
        'page': query.page,
        'size': query.size,
        if (query.search.trim().isNotEmpty)
          'search': query.search.trim(),
        if (query.active != null) 'active': query.active,
        'sortBy': query.sortBy,
        'direction': query.direction,
      },
    );

    return ProductPage.fromJson(response.data!);
  }

  Future<Product> get(int id) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/products/$id',
    );

    return Product.fromJson(response.data!);
  }

  Future<Product> create({
    required String productCode,
    required String productName,
    String? description,
    required String unitOfMeasurement,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/products',
      data: _writeBody(
        productCode,
        productName,
        description,
        unitOfMeasurement,
      ),
    );

    return Product.fromJson(response.data!);
  }

  Future<Product> update({
    required int id,
    required String productCode,
    required String productName,
    String? description,
    required String unitOfMeasurement,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/products/$id',
      data: _writeBody(
        productCode,
        productName,
        description,
        unitOfMeasurement,
      ),
    );

    return Product.fromJson(response.data!);
  }

  Future<Product> updateStatus({
    required int id,
    required bool active,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/products/$id/status',
      data: {'active': active},
    );

    return Product.fromJson(response.data!);
  }

  Map<String, dynamic> _writeBody(
      String productCode,
      String productName,
      String? description,
      String unitOfMeasurement,
      ) => {
    'productCode': productCode.trim(),
    'productName': productName.trim(),
    'description': description?.trim().isEmpty == true
        ? null
        : description?.trim(),
    'unitOfMeasurement': unitOfMeasurement,
  };
}