import 'dart:async';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/config/game_settings.dart';
import '../../app/router/app_router.dart';
import '../../app/theme/alchemy_theme.dart';
import '../../core/engine/models/match_models.dart';
import '../../services/progress_service.dart';
import '../../services/pvp_service.dart';
import '../../services/supabase_service.dart';

/// 1v1 PvP Lobby controlled remotely via Supabase `game_settings`:
/// - Friend Room Code (`pvp_friend_enabled`)
/// - Ranked 1v1 (`pvp_ranked_enabled` — starts false, toggleable in Postgres)
/// - Automatic Bot Fallback (`pvp_bot_fallback_sec`, default 15s)
class PvpLobbyScreen extends StatefulWidget {
  const PvpLobbyScreen({
    super.key,
    required this.settings,
    required this.progressController,
  });

  final GameSettings settings;
  final PlayerProgressController progressController;

  @override
  State<PvpLobbyScreen> createState() => _PvpLobbyScreenState();
}

class _PvpLobbyScreenState extends State<PvpLobbyScreen> {
  final TextEditingController _roomCodeCtrl = TextEditingController();
  bool _loading = false;
  String? _createdRoomCode;
  String? _statusText;
  Timer? _fallbackTimer;
  int _fallbackRemaining = 0;

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    _roomCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _createFriendRoom() async {
    setState(() {
      _loading = true;
      _statusText = null;
    });
    final res = await PvpService.createMatch(
      mode: 'friend',
      deck: widget.progressController.progress.activeDeck,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res.isOk) {
        _createdRoomCode = res.roomCode;
        _statusText = 'Oda kuruldu! Arkadaşına kodu gönder: ${res.roomCode}';
      } else {
        _statusText = res.error;
      }
    });
  }

  Future<void> _joinFriendRoom() async {
    final code = _roomCodeCtrl.text.trim().toUpperCase();
    if (code.length < 4) {
      setState(() => _statusText = 'Geçerli bir oda kodu gir (ör. A7K9P2).');
      return;
    }
    setState(() {
      _loading = true;
      _statusText = null;
    });
    final res = await PvpService.joinMatch(
      roomCode: code,
      deck: widget.progressController.progress.activeDeck,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _statusText = res.isOk
          ? '✅ Odaya katıldın! Maç ID: ${res.matchId}'
          : res.error;
    });
  }

  void _startRankedWithBotFallback() {
    _fallbackTimer?.cancel();
    setState(() {
      _fallbackRemaining = widget.settings.pvpBotFallbackSec;
      _statusText =
          '🔍 Rakip aranıyor... $_fallbackRemaining sn içinde bulunmazsa akıllı Bot eşleşecek.';
    });

    _fallbackTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_fallbackRemaining <= 1) {
        timer.cancel();
        _launchBotPvpMatch();
      } else {
        setState(() {
          _fallbackRemaining--;
          _statusText =
              '🔍 Rakip aranıyor... $_fallbackRemaining sn içinde Bot eşleşecek.';
        });
      }
    });
  }

  void _launchBotPvpMatch() {
    _fallbackTimer?.cancel();
    setState(() {
      _fallbackRemaining = 0;
      _statusText = null;
    });
    final deck = widget.progressController.progress.activeDeck;
    context.push(
      AppRoutes.duel,
      extra: DuelRouteArgs(
        initialStage: 0,
        initialDifficulty: AiDifficulty.normal,
        customPlayerDeck: deck,
        customBadge: '1v1 Arena',
        customEnemyName: '⚔️ Arena Rakibi',
        customConfig: const MatchConfig(
          playerStartingLp: 20,
          enemyStartingLp: 20,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '🌐 1v1 PvP Arenası',
          style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w900),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 480.w),
          child: ListView(
            padding: EdgeInsets.all(14.r),
            children: [
              // Ranked 1v1 Card (Controlled remotely by `game_settings.pvp_ranked_enabled`)
              Container(
                padding: EdgeInsets.all(14.r),
                decoration: BoxDecoration(
                  color: AlchemyTheme.stoneCard,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: s.pvpRankedEnabled
                        ? AlchemyTheme.alchemyGold
                        : AlchemyTheme.stoneBorder,
                    width: 1.6.r,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '🏆 1v1 Dereceli (Ranked)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 3.h,
                          ),
                          decoration: BoxDecoration(
                            color: s.pvpRankedEnabled
                                ? AlchemyTheme.venomEmerald.withAlpha(40)
                                : AlchemyTheme.mysticPurple.withAlpha(40),
                            borderRadius: BorderRadius.circular(99.r),
                          ),
                          child: Text(
                            s.pvpRankedEnabled ? 'AÇIK' : 'KAPALI',
                            style: TextStyle(
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w900,
                              color: s.pvpRankedEnabled
                                  ? AlchemyTheme.venomEmerald
                                  : const Color(0xFFE9D5FF),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      s.pvpRankedEnabled
                          ? 'ELO eşleşmesi aktif! ${s.pvpBotFallbackSec} sn içinde rakip gelmezse otomatik akıllı Bot devreye girer.'
                          : 'Şu an Supabase `game_settings` tablosunda kapalı (`pvp_ranked_enabled = false`). Güncelleme yayınlamadan tek satır SQL ile anında açılabilir.',
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: AlchemyTheme.mutedAsh,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: s.pvpRankedEnabled
                            ? _startRankedWithBotFallback
                            : null,
                        icon: const Icon(Icons.flash_on_rounded),
                        label: Text(
                          _fallbackRemaining > 0
                              ? 'Aranıyor ($_fallbackRemaining sn)...'
                              : (s.pvpRankedEnabled
                                    ? 'Dereceli Rakip Bul ⚔️'
                                    : 'Yakında Açılacak 🔒'),
                        ),
                      ),
                    ),
                    SizedBox(height: 8.h),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _launchBotPvpMatch,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AlchemyTheme.alchemyGold,
                          side: const BorderSide(
                            color: AlchemyTheme.alchemyGold,
                          ),
                          padding: EdgeInsets.symmetric(vertical: 11.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        child: Text(
                          '🤖 1v1 Bot Fallback Maçını Test Et',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 14.h),

              // Friend Room Code 1v1 Card
              Container(
                padding: EdgeInsets.all(14.r),
                decoration: BoxDecoration(
                  color: AlchemyTheme.stoneCard,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: AlchemyTheme.mysticPurple.withAlpha(150),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🤝 Arkadaşla 1v1 (Oda Kodu)',
                      style: TextStyle(
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      'Kapalı tuzaklar Supabase RLS (`match_secrets`) ile sunucuda korunur. Tur: ${s.turnTimerSec}sn • Zincir: ${s.chainTimerSec}sn.',
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: AlchemyTheme.mutedAsh,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed:
                            (_loading || !s.pvpFriendEnabled)
                            ? null
                            : _createFriendRoom,
                        icon: const Icon(Icons.add_box_rounded),
                        label: const Text('Yeni Oda Kodu Oluştur'),
                      ),
                    ),
                    if (_createdRoomCode != null) ...[
                      SizedBox(height: 10.h),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(10.r),
                        decoration: BoxDecoration(
                          color: AlchemyTheme.obsidianBg,
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(color: AlchemyTheme.alchemyGold),
                        ),
                        child: Text(
                          'ODA KODU: $_createdRoomCode',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3,
                            color: AlchemyTheme.alchemyGold,
                          ),
                        ),
                      ),
                    ],
                    SizedBox(height: 12.h),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _roomCodeCtrl,
                            textCapitalization: TextCapitalization.characters,
                            maxLength: 6,
                            decoration: InputDecoration(
                              hintText: 'Oda kodu (ör. A7K9P2)',
                              counterText: '',
                              filled: true,
                              fillColor: AlchemyTheme.obsidianBg,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 10.h,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10.r),
                                borderSide: const BorderSide(
                                  color: AlchemyTheme.stoneBorder,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        FilledButton(
                          onPressed:
                              (_loading || !s.pvpFriendEnabled)
                              ? null
                              : _joinFriendRoom,
                          child: const Text('Katıl'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (_statusText != null) ...[
                SizedBox(height: 12.h),
                Container(
                  padding: EdgeInsets.all(12.r),
                  decoration: BoxDecoration(
                    color: AlchemyTheme.stoneCard,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: AlchemyTheme.alchemyGold),
                  ),
                  child: Text(
                    _statusText!,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],

              SizedBox(height: 14.h),
              Text(
                SupabaseService.isReady
                    ? '🟢 Supabase Realtime & Edge Functions bağlı.'
                    : '🟡 Offline moddasın — Oda kodları için SUPABASE_URL ve SUPABASE_ANON_KEY tanımla.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.sp, color: AlchemyTheme.mutedAsh),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
