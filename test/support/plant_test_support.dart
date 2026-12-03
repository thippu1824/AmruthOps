import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:amruth_ops/core/router/app_router.dart';
import 'package:amruth_ops/core/theme/app_theme.dart';
import 'package:amruth_ops/features/auth/data/auth_repository.dart';
import 'package:amruth_ops/features/auth/models/login_response.dart';
import 'package:amruth_ops/features/auth/providers/auth_provider.dart';
import 'package:amruth_ops/features/plants/data/plant_api.dart';
import 'package:amruth_ops/features/plants/data/plant_repository.dart';
import 'package:amruth_ops/features/plants/models/plant.dart';
import 'package:amruth_ops/features/plants/models/plant_page.dart';
import 'package:amruth_ops/features/plants/providers/plant_providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Map<String, dynamic> plantJson({
  int id = 1,
  String plantCode = 'PLANT-01',
  String plantName = 'North Plant',
  String? description = 'Primary plant',
  bool active = true,
}) => {
  'id': id,
  'plantCode': plantCode,
  'plantName': plantName,
  'description': description,
  'active': active,
  'createdAt': '2026-01-02T03:04:05Z',
  'updatedAt': '2026-01-03T03:04:05Z',
};

Map<String, dynamic> plantPageJson({
  List<Map<String, dynamic>>? content,
  int page = 0,
  int size = 20,
  int totalElements = 1,
  int totalPages = 1,
  bool first = true,
  bool last = true,
}) => {
  'content': content ?? [plantJson()],
  'page': page,
  'size': size,
  'totalElements': totalElements,
  'totalPages': totalPages,
  'first': first,
  'last': last,
};

Plant testPlant({
  int id = 1,
  String code = 'PLANT-01',
  String name = 'North Plant',
  String? description = 'Primary plant',
  bool active = true,
}) => Plant.fromJson(
  plantJson(
    id: id,
    plantCode: code,
    plantName: name,
    description: description,
    active: active,
  ),
);

class RecordingHttpAdapter implements HttpClientAdapter {
  RecordingHttpAdapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions options) respond;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(Object body, {int statusCode = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

class FakePlantRepository extends PlantRepository {
  FakePlantRepository({List<Plant> plants = const []})
    : plants = [...plants],
      super(PlantApi(Dio()));

  final List<Plant> plants;
  final List<PlantQuery> listQueries = [];
  final List<({int id, bool active})> statusUpdates = [];
  PlantPage Function(PlantQuery query)? listOverride;
  Completer<PlantPage>? pendingList;
  Object? listError;
  Object? saveError;
  int createCount = 0;
  int updateCount = 0;

  @override
  Future<PlantPage> list(PlantQuery query) async {
    listQueries.add(query);
    if (pendingList != null) return pendingList!.future;
    if (listError != null) throw listError!;
    if (listOverride != null) return listOverride!(query);
    final matching = plants.where((plant) {
      final matchesStatus =
          query.active == null || plant.active == query.active;
      final text = query.search.toLowerCase();
      final matchesText =
          text.isEmpty ||
          plant.plantName.toLowerCase().contains(text) ||
          plant.plantCode.toLowerCase().contains(text);
      return matchesStatus && matchesText;
    }).toList()..sort((a, b) => a.plantName.compareTo(b.plantName));
    final start = query.page * query.size;
    final end = (start + query.size).clamp(0, matching.length).toInt();
    final pageItems = start >= matching.length
        ? <Plant>[]
        : matching.sublist(start, end);
    final totalPages = matching.isEmpty
        ? 0
        : (matching.length / query.size).ceil();
    return PlantPage(
      content: pageItems,
      page: query.page,
      size: query.size,
      totalElements: matching.length,
      totalPages: totalPages,
      first: query.page == 0,
      last: query.page + 1 >= totalPages,
    );
  }

  @override
  Future<Plant> get(int id) async =>
      plants.firstWhere((plant) => plant.id == id);

  @override
  Future<Plant> create({
    required String plantCode,
    required String plantName,
    String? description,
  }) async {
    if (saveError != null) throw saveError!;
    createCount++;
    final plant = testPlant(
      id:
          plants.fold<int>(
            0,
            (largest, item) => item.id > largest ? item.id : largest,
          ) +
          1,
      code: plantCode.trim(),
      name: plantName.trim(),
      description: description?.trim().isEmpty == true
          ? null
          : description?.trim(),
    );
    plants.add(plant);
    return plant;
  }

  @override
  Future<Plant> update({
    required int id,
    required String plantCode,
    required String plantName,
    String? description,
  }) async {
    if (saveError != null) throw saveError!;
    updateCount++;
    final index = plants.indexWhere((plant) => plant.id == id);
    final old = plants[index];
    final plant = testPlant(
      id: id,
      code: plantCode.trim(),
      name: plantName.trim(),
      description: description?.trim().isEmpty == true
          ? null
          : description?.trim(),
      active: old.active,
    );
    plants[index] = plant;
    return plant;
  }

  @override
  Future<Plant> updateStatus({required int id, required bool active}) async {
    if (saveError != null) throw saveError!;
    statusUpdates.add((id: id, active: active));
    final index = plants.indexWhere((plant) => plant.id == id);
    final old = plants[index];
    final changed = testPlant(
      id: id,
      code: old.plantCode,
      name: old.plantName,
      description: old.description,
      active: active,
    );
    plants[index] = changed;
    return changed;
  }
}

class PlantTestAuthRepository extends AuthRepository {
  PlantTestAuthRepository(this.role);

  final String? role;

  @override
  Future<({String username, String role, List<String> roles})?>
  restoreSession() async => role == null
      ? null
      : (username: 'Test Admin', role: role!, roles: [role!]);

  @override
  Future<void> logout() async {}

  @override
  Future<LoginResponse> login({
    required String username,
    required String password,
  }) async => throw UnimplementedError();
}

class PlantAppHarness {
  const PlantAppHarness({required this.router, required this.container});

  final GoRouter router;
  final ProviderContainer container;
}

Future<PlantAppHarness> pumpPlantApp(
  WidgetTester tester, {
  required String? role,
  required FakePlantRepository repository,
  String initialPath = '/super-admin/plants',
}) async {
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(PlantTestAuthRepository(role)),
      plantRepositoryProvider.overrideWithValue(repository),
    ],
  );
  addTearDown(container.dispose);
  final router = container.read(routerProvider);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(0.85)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  router.go(initialPath);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));

  return PlantAppHarness(router: router, container: container);
}
