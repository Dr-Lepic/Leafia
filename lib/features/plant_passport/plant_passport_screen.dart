import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:material_ui/material_ui.dart';

class PlantPassportScreen extends StatelessWidget {
  const PlantPassportScreen({super.key, required this.plantId});

  final int plantId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LeafiaColors.creamCanvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(LeafiaSpacing.pageMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(
                  Icons.arrow_back,
                  color: LeafiaColors.forestGreen,
                ),
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              Text(
                'Plant Passport #$plantId',
                style: LeafiaTypography.tabular(
                  LeafiaTypography.headlineLgMobile,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
