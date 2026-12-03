import 'package:amruth_ops/features/dashboard/presentation/authenticated_app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/plant_test_support.dart';

void main() {
  const cases = <({String role, String home})>[
    (role: 'DISPATCHER', home: '/dispatcher'),
    (role: 'PLANT_COORDINATOR', home: '/plant-coordinator'),
    (role: 'SUPERVISOR', home: '/supervisor'),
  ];

  testWidgets('SUPER_ADMIN can open the plant directory route', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = await pumpPlantApp(
      tester,
      role: 'SUPER_ADMIN',
      repository: FakePlantRepository(),
    );
    await tester.pumpAndSettle();

    expect(
      harness.router.routeInformationProvider.value.uri.path,
      '/super-admin/plants',
    );
    expect(find.text('Plants'), findsNWidgets(2));
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.selectedIndex, 1);
  });

  for (final testCase in cases) {
    testWidgets('${testCase.role} is redirected away from plant routes', (
      tester,
    ) async {
      final harness = await pumpPlantApp(
        tester,
        role: testCase.role,
        repository: FakePlantRepository(),
      );
      await tester.pumpAndSettle();

      expect(
        harness.router.routeInformationProvider.value.uri.path,
        testCase.home,
      );
      expect(find.text('Plants'), findsNothing);
      expect(find.byType(AuthenticatedAppShell), findsOneWidget);
    });
  }

  testWidgets('Plants navigation is present only for Super Admin', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpPlantApp(
      tester,
      role: 'SUPER_ADMIN',
      repository: FakePlantRepository(),
      initialPath: '/super-admin',
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Plants'), findsOneWidget);
  });

  testWidgets('other roles retain their single existing rail destination', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpPlantApp(
      tester,
      role: 'DISPATCHER',
      repository: FakePlantRepository(),
      initialPath: '/dispatcher',
    );
    await tester.pumpAndSettle();

    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.destinations, hasLength(1));
    expect(find.text('Plants'), findsNothing);
  });
}
