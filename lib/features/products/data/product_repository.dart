import 'package:dio/dio.dart';

import '../models/product.dart';
import '../models/product_page.dart';
import 'product_api.dart';

class ProductRepositoryException implements Exception {
  const ProductRepositoryException({
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  factory ProductRepositoryException.fromDio(DioException error) {
    final response = error.response;
    final data = response?.data;

    if (data is Map) {
      final body = Map<String, dynamic>.from(data);
      final rawFieldErrors = body['fieldErrors'];
      final fieldErrors = <String, String>{};

      if (rawFieldErrors is Map) {
        rawFieldErrors.forEach((key, value) {
          if (key is String && value is String) {
            fieldErrors[key] = value;
          }
        });
      }

      final message = body['message'];

      if (message is String && message.trim().isNotEmpty) {
        return ProductRepositoryException(
          message: message,
          statusCode: response?.statusCode,
          fieldErrors: fieldErrors,
        );
      }
    }

    return ProductRepositoryException(
      message: response == null
          ? 'Unable to connect to the server. Check your connection and try again.'
          : 'The server could not complete this request. Please try again.',
      statusCode: response?.statusCode,
    );
  }

  @override
  String toString() => message;
}

class ProductRepository {
  ProductRepository(this._api);

  final ProductApi _api;

  Future<ProductPage> list(ProductQuery query) =>
      _run(() => _api.list(query));

  Future<Product> get(int id) => _run(() => _api.get(id));

  Future<Product> create({
    required String productCode,
    required String productName,
    String? description,
    required String unitOfMeasurement,
  }) =>
      _run(
            () => _api.create(
          productCode: productCode,
          productName: productName,
          description: description,
          unitOfMeasurement: unitOfMeasurement,
        ),
      );

  Future<Product> update({
    required int id,
    required String productCode,
    required String productName,
    String? description,
    required String unitOfMeasurement,
  }) =>
      _run(
            () => _api.update(
          id: id,
          productCode: productCode,
          productName: productName,
          description: description,
          unitOfMeasurement: unitOfMeasurement,
        ),
      );

  Future<Product> updateStatus({
    required int id,
    required bool active,
  }) =>
      _run(() => _api.updateStatus(id: id, active: active));

  Future<T> _run<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on DioException catch (error) {
      throw ProductRepositoryException.fromDio(error);
    }
  }
}