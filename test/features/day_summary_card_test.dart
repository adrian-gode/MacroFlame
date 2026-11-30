import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracking_app/features/diary/presentation/day_summary_card.dart';
import 'package:tracking_app/features/foods/domain/nutrition.dart';
import 'package:tracking_app/features/goals/domain/goal_type.dart';
import 'package:tracking_app/features/goals/domain/macro_calculator.dart';

void main() {
  testWidgets('große Zahlen passen auf ein schmales Handy', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final targets = calculateMacroTargets(
      kcal: 3500,
      bodyWeightKg: 110,
      goal: GoalType.gain,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DaySummaryCard(
            total: const Nutrition(
              kcal: 4875,
              protein: 312,
              carbs: 1240,
              fat: 188,
            ),
            targets: targets,
            onSetGoals: () {},
          ),
        ),
      ),
    );

    expect(find.text('1.375 über Ziel'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
