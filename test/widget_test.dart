
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:amruth_ops/main.dart';

void main() {
  testWidgets('AmruthOps app launches', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: AmruthOpsApp(),
      ),
    );

    expect(find.text('AmruthOps Login'), findsOneWidget);
  });
}
