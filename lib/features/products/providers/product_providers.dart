import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../data/product_api.dart';
import '../data/product_repository.dart';
import '../models/product.dart';
import '../models/product_page.dart';

final productApiProvider = Provider<ProductApi>(
      (ref) => ProductApi(DioClient.instance),
);

final productRepositoryProvider = Provider<ProductRepository>(
      (ref) => ProductRepository(ref.watch(productApiProvider)),
);

final productPageProvider = FutureProvider.family<ProductPage, ProductQuery>(
      (ref, query) => ref.watch(productRepositoryProvider).list(query),
);

final productDetailsProvider = FutureProvider.family<Product, int>(
      (ref, id) => ref.watch(productRepositoryProvider).get(id),
);