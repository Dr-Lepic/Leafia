import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/router.dart';
import 'package:leafia/app/theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: LeafiaApp()));
}

class LeafiaApp extends ConsumerWidget {
  const LeafiaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Leafia',
      debugShowCheckedModeBanner: false,
      theme: LeafiaTheme.light(),
      routerConfig: router,
    );
  }
}
