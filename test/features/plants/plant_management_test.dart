import 'dart:async';

import 'package:amruth_ops/features/plants/data/plant_repository.dart';
import 'package:amruth_ops/features/plants/presentation/plant_details_screen.dart';
import 'package:amruth_ops/features/plants/models/plant_page.dart';
import 'package:amruth_ops/shared/widgets/app_async_states.dart';
import 'package:amruth_ops/shared/widgets/app_status_badge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/plant_test_support.dart';

void main() {
  testWidgets('plant directory displays loading state', (tester) async {
    final repository = FakePlantRepository()
      ..pendingList = Completer<PlantPage>();
    await pumpPlantApp(tester, role: 'SUPER_ADMIN', repository: repository);

    expect(find.byType(AppLoadingIndicator), findsOneWidget);
  });

  testWidgets('plant directory displays empty state and create action', (
    tester,
  ) async {
    await pumpPlantApp(
      tester,
      role: 'SUPER_ADMIN',
      repository: FakePlantRepository(),
    );
    await tester.pumpAndSettle();

    expect(find.text('No plants yet'), findsOneWidget);
    expect(find.text('Create plant'), findsNWidgets(2));
  });

  testWidgets('plant directory displays an API error and retries', (
    tester,
  ) async {
    final repository = FakePlantRepository()
      ..listError = const PlantRepositoryException(
        message: 'Server unavailable',
      );
    await pumpPlantApp(tester, role: 'SUPER_ADMIN', repository: repository);
    await tester.pumpAndSettle();

    expect(find.text('Plants could not be loaded'), findsOneWidget);
    expect(find.text('Server unavailable'), findsOneWidget);
    repository.listError = null;
    repository.plants.add(testPlant());
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('North Plant'), findsOneWidget);
  });

  testWidgets('search and active status filter update the server query', (
    tester,
  ) async {
    final repository = FakePlantRepository(
      plants: [
        testPlant(id: 1, name: 'North Plant'),
        testPlant(id: 2, code: 'SOUTH-02', name: 'South Plant', active: false),
      ],
    );
    await pumpPlantApp(tester, role: 'SUPER_ADMIN', repository: repository);
    await tester.pumpAndSettle();

    expect(find.text('North Plant'), findsOneWidget);
    expect(find.text('South Plant'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'south');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(repository.listQueries.last.search, 'south');
    expect(find.text('North Plant'), findsNothing);
    expect(find.text('South Plant'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Active'));
    await tester.pumpAndSettle();
    expect(repository.listQueries.last.active, isTrue);
    expect(repository.listQueries.last.page, 0);
    expect(find.text('No matching plants'), findsOneWidget);
  });

  testWidgets('plant directory follows backend pagination', (tester) async {
    final repository = FakePlantRepository(
      plants: List.generate(
        21,
        (index) => testPlant(
          id: index + 1,
          code: 'PLANT-${(index + 1).toString().padLeft(2, '0')}',
          name: 'Plant ${(index + 1).toString().padLeft(2, '0')}',
        ),
      ),
    );
    await pumpPlantApp(tester, role: 'SUPER_ADMIN', repository: repository);
    await tester.pumpAndSettle();

    expect(find.text('Page 1 of 2'), findsOneWidget);
    expect(find.text('Plant 20'), findsOneWidget);
    expect(find.text('Plant 21'), findsNothing);
    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(repository.listQueries.last.page, 1);
    expect(find.text('Page 2 of 2'), findsOneWidget);
    expect(find.text('Plant 21'), findsOneWidget);
  });

  testWidgets('create form validates required fields and creates a plant', (
    tester,
  ) async {
    final repository = FakePlantRepository();
    final harness = await pumpPlantApp(
      tester,
      role: 'SUPER_ADMIN',
      repository: repository,
    );
    harness.router.go('/super-admin/plants/new');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create plant').last);
    await tester.pumpAndSettle();
    expect(find.text('Enter a plant code.'), findsOneWidget);
    expect(find.text('Enter a plant name.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), ' NEW-01 ');
    await tester.enterText(fields.at(1), 'New Plant');
    await tester.enterText(fields.at(2), 'Production site');
    await tester.tap(find.text('Create plant').last);
    await tester.pumpAndSettle();

    expect(repository.createCount, 1);
    expect(repository.plants.single.plantCode, 'NEW-01');
    expect(repository.plants.single.plantName, 'New Plant');
    expect(
      harness.router.routeInformationProvider.value.uri.path,
      '/super-admin/plants',
    );
    expect(find.text('New Plant'), findsOneWidget);
  });

  testWidgets('edit form updates a plant and returns to details', (
    tester,
  ) async {
    final repository = FakePlantRepository(plants: [testPlant()]);
    final harness = await pumpPlantApp(
      tester,
      role: 'SUPER_ADMIN',
      repository: repository,
      initialPath: '/super-admin/plants/1',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit plant'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), 'Updated North Plant');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(repository.updateCount, 1);
    expect(repository.plants.single.plantName, 'Updated North Plant');
    expect(
      harness.router.routeInformationProvider.value.uri.path,
      '/super-admin/plants/1',
    );
    expect(find.byType(PlantDetailsScreen), findsOneWidget);
    expect(find.text('Updated North Plant'), findsOneWidget);
  });

  testWidgets('status update requires confirmation and updates status', (
    tester,
  ) async {
    final repository = FakePlantRepository(plants: [testPlant()]);
    await pumpPlantApp(
      tester,
      role: 'SUPER_ADMIN',
      repository: repository,
      initialPath: '/super-admin/plants/1',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Deactivate'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(repository.statusUpdates, isEmpty);

    await tester.tap(find.text('Deactivate').last);
    await tester.pumpAndSettle();
    expect(repository.statusUpdates, [(id: 1, active: false)]);
    expect(find.byType(AppStatusBadge), findsOneWidget);
    expect(find.text('Inactive'), findsOneWidget);
  });

  testWidgets('create displays backend field errors and prevents repeat save', (
    tester,
  ) async {
    final repository = FakePlantRepository()
      ..saveError = const PlantRepositoryException(
        message: 'Plant code is already in use',
        statusCode: 409,
      );
    final harness = await pumpPlantApp(
      tester,
      role: 'SUPER_ADMIN',
      repository: repository,
    );
    harness.router.go('/super-admin/plants/new');
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'PLANT-01');
    await tester.enterText(fields.at(1), 'Duplicate');
    await tester.tap(find.text('Create plant').last);
    await tester.pumpAndSettle();

    expect(find.text('Plant code is already in use'), findsOneWidget);
    expect(repository.createCount, 0);
  });
}
