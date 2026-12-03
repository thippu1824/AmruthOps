import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../data/plant_api.dart';
import '../data/plant_repository.dart';
import '../models/plant.dart';
import '../models/plant_page.dart';

final plantApiProvider = Provider<PlantApi>(
  (ref) => PlantApi(DioClient.instance),
);

final plantRepositoryProvider = Provider<PlantRepository>(
  (ref) => PlantRepository(ref.watch(plantApiProvider)),
);

final plantPageProvider = FutureProvider.family<PlantPage, PlantQuery>(
  (ref, query) => ref.watch(plantRepositoryProvider).list(query),
);

final plantDetailsProvider = FutureProvider.family<Plant, int>(
  (ref, id) => ref.watch(plantRepositoryProvider).get(id),
);
