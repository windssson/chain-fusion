import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'app/config/game_settings.dart';
import 'app/theme/alchemy_theme.dart';
import 'core/data/elements_catalog.dart';
import 'core/data/fusions_catalog.dart';
import 'features/codex/fusion_codex_screen.dart';
import 'features/duel/duel_screen.dart';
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
  final Set<String> _discoveredFusions = <String>{};

  @override
  void initState() {
    super.initState();
    _vfxGame = ArenaVfxGame();
  }

  void _openDuel(int stage) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DuelScreen(
          initialStage: stage,
          sharedDiscoveredFusions: _discoveredFusions,
        ),
      ),
    );
  }

  void _openCodex() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FusionCodexScreen(
          discoveredFusions: _discoveredFusions,
        ),
      ),
    );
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
                child: SingleChildScrollView(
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
                      FilledButton.icon(
                        onPressed: () => _openDuel(1),
                        icon: const Icon(Icons.school_rounded),
                        label: const Text('🎓 3 Mini Maç Başla (Öğretici)'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => _openDuel(0),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AlchemyTheme.parchmentText,
                          side: const BorderSide(
                            color: AlchemyTheme.alchemyGold,
                            width: 1.5,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.bolt_rounded),
                        label: const Text(
                          '⚔️ Serbest Düello (20 LP)',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _openCodex,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AlchemyTheme.parchmentText,
                          side: const BorderSide(
                            color: AlchemyTheme.stoneBorder,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.menu_book_rounded),
                        label: Text(
                          '📖 Füzyon Kodeksi ($fusionCount Tarif)',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'SİSTEM DURUMU',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: AlchemyTheme.alchemyGold,
                                  letterSpacing: 1,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _StatusRow(
                                label: 'Başlangıç Destesi',
                                value: '$starterCount Kart (4 Element × 3)',
                              ),
                              _StatusRow(
                                label: 'Füzyon Kodeksi',
                                value: '$fusionCount Kombinasyon',
                              ),
                              _StatusRow(
                                label: '1v1 Ranked PvP',
                                value: widget.settings.pvpRankedEnabled
                                    ? 'AÇIK'
                                    : 'KAPALI (game_settings)',
                              ),
                              _StatusRow(
                                label: 'Supabase',
                                value: SupabaseService.isReady
                                    ? 'Bağlı'
                                    : 'Offline Mod',
                              ),
                            ],
                          ),
                        ),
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
              style: const TextStyle(fontSize: 12.5, color: AlchemyTheme.mutedAsh),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
