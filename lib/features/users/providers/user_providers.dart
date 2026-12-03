import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../data/user_api.dart';
import '../data/user_repository.dart';
import '../models/app_user.dart';
import '../models/user_page.dart';

final userApiProvider = Provider<UserApi>((ref) => UserApi(DioClient.instance));

final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepository(ref.watch(userApiProvider)),
);

final userPageProvider = FutureProvider.family<UserPage, UserQuery>(
  (ref, query) => ref.watch(userRepositoryProvider).list(query),
);

final userDetailsProvider = FutureProvider.family<AppUser, int>(
  (ref, id) => ref.watch(userRepositoryProvider).get(id),
);
