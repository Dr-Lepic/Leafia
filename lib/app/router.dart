import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/shell_scaffold.dart';
import 'package:leafia/features/explore/encyclopedia_screen.dart';
import 'package:leafia/features/explore/species_compare_screen.dart';
import 'package:leafia/features/explore/species_detail_screen.dart';
import 'package:leafia/features/plant_passport/ghost_overlay_camera_screen.dart';
import 'package:leafia/features/plant_passport/plant_passport_screen.dart';
import 'package:leafia/features/plants/my_plants_screen.dart';
import 'package:leafia/features/propagate/propagate_screen.dart';
import 'package:leafia/features/recipes/recipes_screen.dart';
import 'package:leafia/features/settings/settings_screen.dart';
import 'package:leafia/features/today/today_screen.dart';
import 'package:leafia/features/tools/botanist_chat_screen.dart';
import 'package:leafia/features/tools/light_meter_screen.dart';
import 'package:leafia/features/tools/plant_doctor_screen.dart';
import 'package:leafia/features/tools/plant_scanner_screen.dart';
import 'package:leafia/features/tools/tools_hub_screen.dart';
import 'package:material_ui/material_ui.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/today',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return LeafiaShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                name: 'today',
                builder: (context, state) => const TodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/plants',
                name: 'plants',
                builder: (context, state) => const MyPlantsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    name: 'plantPassport',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final id = int.tryParse(state.pathParameters['id'] ?? '');
                      return PlantPassportScreen(plantId: id ?? 0);
                    },
                    routes: [
                      GoRoute(
                        path: 'ghost-camera',
                        name: 'ghostOverlayCamera',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (context, state) {
                          final id = int.tryParse(
                            state.pathParameters['id'] ?? '',
                          );
                          return GhostOverlayCameraScreen(plantId: id ?? 0);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/propagate',
                name: 'propagate',
                builder: (context, state) => const PropagateScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/recipes',
                name: 'recipes',
                builder: (context, state) => const RecipesScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/explore',
        name: 'explore',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const EncyclopediaScreen(),
        routes: [
          GoRoute(
            path: 'compare',
            name: 'speciesCompare',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => SpeciesCompareScreen(
              initialFirstKey: state.uri.queryParameters['a'],
              initialSecondKey: state.uri.queryParameters['b'],
            ),
          ),
          GoRoute(
            path: ':speciesKey',
            name: 'speciesDetail',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => SpeciesDetailScreen(
              speciesKey: state.pathParameters['speciesKey'] ?? '',
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/tools',
        name: 'tools',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ToolsHubScreen(),
        routes: [
          GoRoute(
            path: 'identify',
            name: 'plantScanner',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => const PlantScannerScreen(),
          ),
          GoRoute(
            path: 'light-meter',
            name: 'lightMeter',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => const LightMeterScreen(),
          ),
          GoRoute(
            path: 'doctor',
            name: 'plantDoctor',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => PlantDoctorScreen(
              initialPlantId: int.tryParse(
                state.uri.queryParameters['plantId'] ?? '',
              ),
            ),
          ),
          GoRoute(
            path: 'botanist',
            name: 'botanistChat',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => BotanistChatScreen(
              initialPlantId: int.tryParse(
                state.uri.queryParameters['plantId'] ?? '',
              ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});
