import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/shell_scaffold.dart';
import 'package:leafia/app/theme.dart';
import 'package:material_ui/material_ui.dart';

GoRouter _createShellTestRouter() {
  return GoRouter(
    initialLocation: '/today',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            LeafiaShellScaffold(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                builder: (context, state) => const Center(child: Text('Today Body')),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/plants',
                builder: (context, state) => const Center(child: Text('Plants Body')),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/propagate',
                builder: (context, state) =>
                    const Center(child: Text('Propagate Body')),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/recipes',
                builder: (context, state) => const Center(child: Text('Recipes Body')),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

void main() {
  group('LeafiaDarkColors & LeafiaTheme.dark()', () {
    test('defines expected Dark Botanical palette tokens', () {
      expect(LeafiaDarkColors.canvas, const Color(0xFF141816));
      expect(LeafiaDarkColors.surfaceCard, const Color(0xFF1C221F));
      expect(LeafiaDarkColors.surfaceSubtle, const Color(0xFF252D29));
      expect(LeafiaDarkColors.outlineSubtle, const Color(0xFF313B35));
      expect(LeafiaDarkColors.onCanvas, const Color(0xFFF2F1EC));
      expect(LeafiaDarkColors.textMuted, const Color(0xFFA8B3AC));
      expect(LeafiaDarkColors.forestGreen, const Color(0xFF68B48B));
      expect(LeafiaDarkColors.sageTint, const Color(0xFF213B2E));
      expect(LeafiaDarkColors.terracottaClay, const Color(0xFFE08A6E));
      expect(LeafiaDarkColors.terracottaTint, const Color(0xFF45261D));
      expect(LeafiaDarkColors.waterBlue, const Color(0xFF62B8EA));
      expect(LeafiaDarkColors.waterTint, const Color(0xFF19364A));
      expect(LeafiaDarkColors.sunAmber, const Color(0xFFF0AC42));
    });

    test('preserves LeafiaColors light tokens and LeafiaTheme.light()', () {
      final light = LeafiaTheme.light();
      expect(light.brightness, Brightness.light);
      expect(light.scaffoldBackgroundColor, LeafiaColors.creamCanvas);
      expect(light.colorScheme.primary, LeafiaColors.forestGreen);
      expect(LeafiaColors.creamCanvas, const Color(0xFFF7F6F1));
      expect(LeafiaColors.forestGreen, const Color(0xFF2D5A43));
    });

    test('builds complete Material 3 Dark Botanical ThemeData', () {
      final dark = LeafiaTheme.dark();

      expect(dark.useMaterial3, isTrue);
      expect(dark.brightness, Brightness.dark);
      expect(dark.colorScheme.brightness, Brightness.dark);
      expect(dark.scaffoldBackgroundColor, LeafiaDarkColors.canvas);
      expect(dark.dividerColor, LeafiaDarkColors.outlineSubtle);

      // ColorScheme checks
      expect(dark.colorScheme.primary, LeafiaDarkColors.forestGreen);
      expect(dark.colorScheme.primaryContainer, LeafiaDarkColors.sageTint);
      expect(dark.colorScheme.secondary, LeafiaDarkColors.terracottaClay);
      expect(
        dark.colorScheme.secondaryContainer,
        LeafiaDarkColors.terracottaTint,
      );
      expect(dark.colorScheme.tertiary, LeafiaDarkColors.waterBlue);
      expect(dark.colorScheme.tertiaryContainer, LeafiaDarkColors.waterTint);
      expect(dark.colorScheme.surface, LeafiaDarkColors.canvas);
      expect(dark.colorScheme.onSurface, LeafiaDarkColors.onCanvas);
      expect(dark.colorScheme.onSurfaceVariant, LeafiaDarkColors.textMuted);
      expect(dark.colorScheme.outline, LeafiaDarkColors.outlineSubtle);

      // Typography checks
      expect(dark.textTheme.displayLarge?.color, LeafiaDarkColors.onCanvas);
      expect(dark.textTheme.headlineLarge?.color, LeafiaDarkColors.onCanvas);
      expect(dark.textTheme.headlineMedium?.color, LeafiaDarkColors.onCanvas);
      expect(dark.textTheme.titleMedium?.color, LeafiaDarkColors.onSurfaceCard);
      expect(dark.textTheme.bodyMedium?.color, LeafiaDarkColors.onSurfaceCard);
      expect(dark.textTheme.bodySmall?.color, LeafiaDarkColors.textMuted);
      expect(dark.textTheme.labelLarge?.color, LeafiaDarkColors.onSurfaceCard);
      expect(dark.textTheme.labelSmall?.color, LeafiaDarkColors.textMuted);

      // Surface component theme checks
      expect(dark.cardTheme.color, LeafiaDarkColors.surfaceCard);
      expect(dark.inputDecorationTheme.filled, isTrue);
      expect(
        dark.inputDecorationTheme.fillColor,
        LeafiaDarkColors.surfaceSubtle,
      );
      expect(dark.snackBarTheme.backgroundColor, LeafiaDarkColors.surfaceSubtle);
      expect(dark.bottomSheetTheme.backgroundColor, LeafiaDarkColors.surfaceCard);
      expect(dark.dialogTheme.backgroundColor, LeafiaDarkColors.surfaceCard);
    });
  });

  group('LeafiaShellScaffold dark mode adaptation', () {
    testWidgets(
      'renders Dark Botanical canvas and floating bottom nav on narrow screens',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final router = _createShellTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            theme: LeafiaTheme.light(),
            darkTheme: LeafiaTheme.dark(),
            themeMode: ThemeMode.dark,
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
        expect(scaffold.backgroundColor, LeafiaDarkColors.canvas);

        // Verify floating bottom nav container uses dark surfaceCard & outlineSubtle.
        final navDecoratedBoxes = tester
            .widgetList<DecoratedBox>(find.byType(DecoratedBox))
            .where((box) {
              final dec = box.decoration;
              return dec is BoxDecoration &&
                  dec.color == LeafiaDarkColors.surfaceCard &&
                  dec.borderRadius == LeafiaRadii.borderXl;
            });
        expect(navDecoratedBoxes, isNotEmpty);

        // Active Today tab uses dark sageTint pill and dark forestGreen icon/label.
        final activeIcon = tester.widget<Icon>(find.byIcon(Icons.wb_sunny));
        expect(activeIcon.color, LeafiaDarkColors.forestGreen);

        final inactiveIcon = tester.widget<Icon>(
          find.byIcon(Icons.local_florist_outlined),
        );
        expect(inactiveIcon.color, LeafiaDarkColors.textMuted);

        // Tap My Plants tab and verify active state transitions in dark mode.
        await tester.tap(find.text('My Plants'));
        await tester.pumpAndSettle();
        expect(find.text('Plants Body'), findsOneWidget);
        final activePlantsIcon = tester.widget<Icon>(
          find.byIcon(Icons.local_florist),
        );
        expect(activePlantsIcon.color, LeafiaDarkColors.forestGreen);
      },
    );

    testWidgets(
      'renders Dark Botanical NavigationRail on wide screens (>=600dp)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(768, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final router = _createShellTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            theme: LeafiaTheme.light(),
            darkTheme: LeafiaTheme.dark(),
            themeMode: ThemeMode.dark,
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
        expect(scaffold.backgroundColor, LeafiaDarkColors.canvas);

        final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
        expect(rail.backgroundColor, LeafiaDarkColors.surfaceCard);
        expect(rail.indicatorColor, LeafiaDarkColors.sageTint);
        expect(rail.selectedIconTheme?.color, LeafiaDarkColors.forestGreen);
        expect(rail.unselectedIconTheme?.color, LeafiaDarkColors.textMuted);

        final divider = tester.widget<VerticalDivider>(
          find.byType(VerticalDivider),
        );
        expect(divider.color, LeafiaDarkColors.outlineSubtle);
      },
    );

    testWidgets(
      'keeps Light Botanical colors unchanged when ThemeMode.light is active',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final router = _createShellTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            theme: LeafiaTheme.light(),
            darkTheme: LeafiaTheme.dark(),
            themeMode: ThemeMode.light,
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
        expect(scaffold.backgroundColor, LeafiaColors.creamCanvas);

        final activeIcon = tester.widget<Icon>(find.byIcon(Icons.wb_sunny));
        expect(activeIcon.color, LeafiaColors.forestGreen);
      },
    );
  });

  group('Android brand identity XML assets', () {
    test('adaptive icon, status-bar icon, and Android 12+ splash XMLs exist', () {
      final statIcon = File(
        'android/app/src/main/res/drawable/ic_stat_leafia.xml',
      );
      final launcherBg = File(
        'android/app/src/main/res/drawable/ic_launcher_background.xml',
      );
      final launcherFg = File(
        'android/app/src/main/res/drawable/ic_launcher_foreground.xml',
      );
      final adaptiveIcon = File(
        'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
      );
      final lightSplash = File(
        'android/app/src/main/res/values-v31/styles.xml',
      );
      final darkSplash = File(
        'android/app/src/main/res/values-night-v31/styles.xml',
      );

      expect(statIcon.existsSync(), isTrue);
      expect(launcherBg.existsSync(), isTrue);
      expect(launcherFg.existsSync(), isTrue);
      expect(adaptiveIcon.existsSync(), isTrue);
      expect(lightSplash.existsSync(), isTrue);
      expect(darkSplash.existsSync(), isTrue);

      expect(statIcon.readAsStringSync(), contains('#FFFFFF'));
      expect(launcherBg.readAsStringSync(), contains('#2D5A43'));
      expect(launcherFg.readAsStringSync(), contains('#F7F6F1'));
      expect(launcherFg.readAsStringSync(), contains('#B7D6C0'));
      expect(adaptiveIcon.readAsStringSync(), contains('ic_launcher_background'));
      expect(adaptiveIcon.readAsStringSync(), contains('ic_launcher_foreground'));
      expect(adaptiveIcon.readAsStringSync(), contains('ic_stat_leafia'));
      expect(lightSplash.readAsStringSync(), contains('#F7F6F1'));
      expect(
        lightSplash.readAsStringSync(),
        contains('@drawable/ic_launcher_foreground'),
      );
      expect(darkSplash.readAsStringSync(), contains('#141816'));
      expect(
        darkSplash.readAsStringSync(),
        contains('@drawable/ic_launcher_foreground'),
      );
    });
  });
}
