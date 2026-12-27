import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/daylight_arc_widget.dart';
import 'package:leafia/core/widgets/hold_to_act_button.dart';
import 'package:leafia/core/widgets/plant_mood_avatar.dart';
import 'package:leafia/core/widgets/queue_complete_celebration.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      theme: LeafiaTheme.light(),
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('DaylightArcWidget & computeSolarFraction', () {
    final sunrise = DateTime(2026, 12, 10, 6, 0);
    final sunset = DateTime(2026, 12, 10, 18, 0);

    test('clamps solar fraction safely before sunrise, midday, and after sunset', () {
      expect(
        computeSolarFraction(
          now: DateTime(2026, 12, 10, 4, 30),
          sunrise: sunrise,
          sunset: sunset,
        ),
        0.0,
      );
      expect(
        computeSolarFraction(
          now: DateTime(2026, 12, 10, 12, 0),
          sunrise: sunrise,
          sunset: sunset,
        ),
        closeTo(0.5, 0.001),
      );
      expect(
        computeSolarFraction(
          now: DateTime(2026, 12, 10, 21, 0),
          sunrise: sunrise,
          sunset: sunset,
        ),
        1.0,
      );
    });

    testWidgets('renders sunrise and sunset time labels and settles cleanly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          DaylightArcWidget(
            now: DateTime(2026, 12, 10, 9, 30),
            sunrise: DateTime(2026, 12, 10, 6, 42),
            sunset: DateTime(2026, 12, 10, 17, 18),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('6:42'), findsOneWidget);
      expect(find.text('5:18'), findsOneWidget);
    });
  });

  group('TactileButton', () {
    testWidgets('fires onPressed on tap and ignores taps when disabled', (
      WidgetTester tester,
    ) async {
      var tapped = 0;
      await tester.pumpWidget(
        wrap(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TactileButton(
                label: 'Mark Rotated',
                icon: Icons.rotate_right,
                backgroundColor: LeafiaColors.terracottaDeep,
                foregroundColor: LeafiaColors.onTerracottaDeep,
                lipColor: LeafiaColors.terracottaLip,
                onPressed: () => tapped++,
              ),
              const SizedBox(height: 12),
              const TactileButton.subtle(label: 'Disabled', onPressed: null),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Mark Rotated'));
      await tester.pumpAndSettle();
      expect(tapped, 1);

      await tester.tap(find.text('Disabled'));
      await tester.pumpAndSettle();
      expect(tapped, 1);
    });
  });

  group('HoldToActButton', () {
    testWidgets('early release cancels fill without calling onCompleted', (
      WidgetTester tester,
    ) async {
      var completedCount = 0;
      await tester.pumpWidget(
        wrap(
          SizedBox(
            width: 220,
            child: HoldToActButton(
              label: 'Hold to Water',
              completedLabel: 'Watered',
              icon: Icons.water_drop,
              backgroundColor: LeafiaColors.waterBlueDeep,
              lipColor: LeafiaColors.waterBlueLip,
              fillColor: LeafiaColors.waterTint.withValues(alpha: 0.35),
              onCompleted: () => completedCount++,
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Hold to Water')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(completedCount, 0);
      expect(find.text('Hold to Water'), findsOneWidget);
    });

    testWidgets('holding >= 850ms completes and morphs to completedLabel', (
      WidgetTester tester,
    ) async {
      var completedCount = 0;
      await tester.pumpWidget(
        wrap(
          SizedBox(
            width: 220,
            child: HoldToActButton(
              label: 'Hold to Water',
              completedLabel: 'Watered',
              icon: Icons.water_drop,
              backgroundColor: LeafiaColors.waterBlueDeep,
              lipColor: LeafiaColors.waterBlueLip,
              fillColor: LeafiaColors.waterTint.withValues(alpha: 0.35),
              onCompleted: () => completedCount++,
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Hold to Water')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(completedCount, 1);
      expect(find.text('Watered'), findsOneWidget);
    });
  });

  group('PlantMoodAvatar & QueueCompleteCelebration', () {
    testWidgets('PlantMoodAvatar renders all 4 moods and maps PlantStatus', (
      WidgetTester tester,
    ) async {
      expect(plantMoodFromStatus(PlantStatus.thriving), PlantMood.thriving);
      expect(plantMoodFromStatus(PlantStatus.thirsty), PlantMood.thirsty);
      expect(
        plantMoodFromStatus(PlantStatus.quarantined),
        PlantMood.quarantined,
      );

      await tester.pumpWidget(
        wrap(
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlantMoodAvatar(mood: PlantMood.thriving),
              PlantMoodAvatar(mood: PlantMood.thirsty),
              PlantMoodAvatar(mood: PlantMood.fed),
              PlantMoodAvatar(mood: PlantMood.quarantined),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PlantMoodAvatar), findsNWidgets(4));
    });

    testWidgets('QueueCompleteCelebration plays burst and settles cleanly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const SizedBox(
            width: 300,
            height: 300,
            child: QueueCompleteCelebration(triggerCount: 1),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(find.byType(QueueCompleteCelebration), findsOneWidget);
    });
  });
}
