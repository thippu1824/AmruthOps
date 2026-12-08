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

// Request parameters for filtered worker lists.
typedef FilteredWorkerQuery = ({
WorkerQuery query,
String? gender,
String? labourOrigin,
bool? availableForDefaultTeam,
DateTime? availableForWorkDate,
});

// Used by screens that need gender, labour-origin,
// default-team and date-based availability filtering.
final filteredWorkerPageProvider =
FutureProvider.family<WorkerPage, FilteredWorkerQuery>(
      (ref, request) => ref.watch(workerRepositoryProvider).list(
    request.query,
    gender: request.gender,
    labourOrigin: request.labourOrigin,
    availableForDefaultTeam: request.availableForDefaultTeam,
    availableForWorkDate: request.availableForWorkDate,
  ),
);

final workerDetailsProvider = FutureProvider.family<Worker, int>(
      (ref, id) => ref.watch(workerRepositoryProvider).get(id),
);