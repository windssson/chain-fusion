import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app/config/game_settings.dart';
import 'app/router/app_router.dart';
import 'app/theme/alchemy_theme.dart';
import 'services/auth_service.dart';
import 'services/progress_service.dart';
import 'services/supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize();
  final settings = await SupabaseService.fetchGameSettings();
  final progressController = PlayerProgressController();
  await progressController.load();
  await AuthService.ensureGuestSession(progressController);
  runApp(
    ChainFusionApp(
      settings: settings,
      progressController: progressController,
    ),
  );
}

class ChainFusionApp extends StatefulWidget {
  const ChainFusionApp({
    super.key,
    this.settings = GameSettings.defaults,
    this.progressController,
  });

  final GameSettings settings;
  final PlayerProgressController? progressController;

  @override
  State<ChainFusionApp> createState() => _ChainFusionAppState();
}

class _ChainFusionAppState extends State<ChainFusionApp> {
  late final PlayerProgressController _progressController;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _progressController =
        widget.progressController ?? PlayerProgressController();
    _router = createAppRouter(
      settings: widget.settings,
      progressController: _progressController,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    if (widget.progressController == null) {
      _progressController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, _) {
        return MaterialApp.router(
          title: 'Chain Fusion',
          debugShowCheckedModeBanner: false,
          theme: AlchemyTheme.dark(),
          routerConfig: _router,
        );
      },
    );
  }
}
