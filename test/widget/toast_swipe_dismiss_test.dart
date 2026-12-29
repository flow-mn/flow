import "package:flow/theme/flow_custom_colors.dart";
import "package:flow/utils/extensions/toast.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:toastification/toastification.dart";

void main() {
  const String message = "Saved";
  const double flingSpeed = 1500.0;

  Future<void> showToast(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: const [
            FlowCustomColors(
              income: Color(0xFF32CC70),
              expense: Color(0xFFC42525),
              semi: Color(0xFF888888),
            ),
          ],
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => context.showToast(text: message),
                child: const Text("show"),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text("show"));
    await tester.pumpAndSettle();
    expect(find.text(message), findsOneWidget);
  }

  Future<void> fling(WidgetTester tester, Offset offset) async {
    await tester.fling(find.text(message), offset, flingSpeed);
    await tester.pumpAndSettle();
  }

  // Lets the auto close timer and overlay removal finish between tests.
  Future<void> cleanUp(WidgetTester tester) async {
    toastification.dismissAll(delayForAnimation: false);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 6));
  }

  for (final (String name, Offset offset) in const [
    ("up", Offset(0.0, -200.0)),
    ("left", Offset(-200.0, 0.0)),
    ("right", Offset(200.0, 0.0)),
  ]) {
    testWidgets("flinging $name dismisses the toast", (tester) async {
      await showToast(tester);

      await fling(tester, offset);

      expect(find.text(message), findsNothing);
      await cleanUp(tester);
    });
  }

  testWidgets("flinging up right before it auto closes works", (tester) async {
    await showToast(tester);
    await tester.pump(const Duration(milliseconds: 4000));

    await tester.fling(
      find.text(message),
      const Offset(0.0, -200.0),
      flingSpeed,
    );
    for (int i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(tester.takeException(), isNull);
    expect(find.text(message), findsNothing);
    await cleanUp(tester);
  });

  testWidgets("flinging down keeps the toast", (tester) async {
    await showToast(tester);

    await fling(tester, const Offset(0.0, 200.0));

    expect(find.text(message), findsOneWidget);
    await cleanUp(tester);
  });
}
