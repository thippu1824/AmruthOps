
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../data/default_team_api.dart';
import '../../default_team/data/default_team_repository.dart';
import '../models/plant_default_team.dart';

final defaultTeamApiProvider = Provider<DefaultTeamApi>(
      (ref) => DefaultTeamApi(DioClient.instance),
);

final defaultTeamRepositoryProvider = Provider<DefaultTeamRepository>(
      (ref) => DefaultTeamRepository(
    ref.watch(defaultTeamApiProvider),
  ),
);

final defaultTeamProvider =
FutureProvider.family<PlantDefaultTeam, int>(
      (ref, plantId) {
    return ref
        .watch(defaultTeamRepositoryProvider)
        .getDefaultTeam(plantId);
  },
);
