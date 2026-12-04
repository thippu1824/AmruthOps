
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../data/worker_api.dart';
import '../data/worker_repository.dart';
import '../models/worker.dart';
import '../models/worker_page.dart';

final workerApiProvider = Provider<WorkerApi>(
      (ref) => WorkerApi(DioClient.instance),
);

final workerRepositoryProvider = Provider<WorkerRepository>(
      (ref) => WorkerRepository(ref.watch(workerApiProvider)),
);

final workerPageProvider = FutureProvider.family<WorkerPage, WorkerQuery>(
      (ref, query) => ref.watch(workerRepositoryProvider).list(query),
);

final workerDetailsProvider = FutureProvider.family<Worker, int>(
      (ref, id) => ref.watch(workerRepositoryProvider).get(id),
);
