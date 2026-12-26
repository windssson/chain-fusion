import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'app/config/game_settings.dart';
import 'app/theme/alchemy_theme.dart';
import 'core/data/elements_catalog.dart';
import 'core/data/fusions_catalog.dart';
import 'services/supabase_service.dart';
import 'vfx/arena_vfx_game.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize();
  final settings = await SupabaseService.fetchGameSettings();
  runApp(ChainFusionApp(settings: settings));
}

class ChainFusionApp extends StatelessWidget {
  const ChainFusionApp({
    super.key,
    this.settings = GameSettings.defaults,
  });

  final GameSettings settings;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chain Fusion',
      debugShowCheckedModeBanner: false,
      theme: AlchemyTheme.dark(),
      home: HomeLobbyScreen(settings: settings),
    );
  }
}

class HomeLobbyScreen extends StatefulWidget {
  const HomeLobbyScreen({super.key, required this.settings});

  final GameSettings settings;

  @override
  State<HomeLobbyScreen> createState() => _HomeLobbyScreenState();
}

class _HomeLobbyScreenState extends State<HomeLobbyScreen> {
  late final ArenaVfxGame _vfxGame;

  @override
  void initState() {
    super.initState();
    _vfxGame = ArenaVfxGame();
  }

  @override
  Widget build(BuildContext context) {
    final starterCount = ElementsCatalog.buildStarterDeck().length;
    final fusionCount = FusionsCatalog.all.length;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: GameWidget(game: _vfxGame),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        '⚔️ CHAIN FUSION',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                          color: AlchemyTheme.alchemyGold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        '3 Şerit • Canlı Füzyon • Gizli Tuzak & Zincir',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: AlchemyTheme.mutedAsh,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'HAFTA 1 ÇEKİRDEK HAZIR',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AlchemyTheme.alchemyGold,
                                  letterSpacing: 1,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _StatusRow(
                                label: 'Başlangıç Destesi',
                                value: '$starterCount Kart (4 Element × 3)',
                              ),
                              _StatusRow(
                                label: 'Füzyon Kodeksi',
                                value: '$fusionCount Kombinasyon',
                              ),
                              _StatusRow(
                                label: '1v1 Ranked PvP (game_settings)',
                                value: widget.settings.pvpRankedEnabled
                                    ? 'AÇIK'
                                    : 'KAPALI (Flag ile açılır)',
                              ),
                              _StatusRow(
                                label: 'Supabase Bağlantısı',
                                value: SupabaseService.isReady
                                    ? 'Bağlı'
                                    : 'Offline Mod',
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () {
                          final box = context.findRenderObject() as RenderBox?;
                          if (box != null) {
                            _vfxGame.playFusionBurst(
                              Offset(box.size.width / 2, box.size.height / 2),
                            );
                          }
                        },
                        icon: const Icon(Icons.auto_awesome),
                        label: const Text('Simya VFX Test Et ✨'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AlchemyTheme.mutedAsh),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
