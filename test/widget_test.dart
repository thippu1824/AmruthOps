import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amruth_ops/features/auth/data/auth_repository.dart';
import 'package:amruth_ops/features/auth/providers/auth_provider.dart';

import 'package:amruth_ops/main.dart';

void main() {
  testWidgets('startup route resolves while restoration is pending', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(PendingSessionRepository()),
        ],
        child: const AmruthOpsApp(),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}

class PendingSessionRepository extends AuthRepository {
  @override
  Future<({String username, String role, List<String> roles})?>
  restoreSession() =>
      Completer<({String username, String role, List<String> roles})?>().future;
}
