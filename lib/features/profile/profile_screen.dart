import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/alchemy_theme.dart';
import '../../core/data/fusions_catalog.dart';
import '../../core/engine/models/match_models.dart';
import '../../core/engine/models/player_stats.dart';
import '../../services/auth_service.dart';
import '../../services/progress_service.dart';

/// Dark Fantasy Profile, Guest -> Google Account Linking, and Match Statistics screen.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.progressController});

  final PlayerProgressController progressController;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _nameCtrl;
  bool _authLoading = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(
      text: widget.progressController.progress.profile.displayName,
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _saveName() {
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      setState(() => _notice = 'Oyuncu adı en az 2 karakter olmalıdır.');
      return;
    }
    widget.progressController.updateProfile(displayName: name);
    setState(() => _notice = '✅ Oyuncu adı güncellendi: $name');
  }

  Future<void> _linkGoogle() async {
    setState(() {
      _authLoading = true;
      _notice = null;
    });
    final res = await AuthService.linkGoogleAccount(widget.progressController);
    if (!mounted) return;
    setState(() {
      _authLoading = false;
      _notice = res.message;
    });
  }

  Future<void> _signOut() async {
    setState(() {
      _authLoading = true;
      _notice = null;
    });
    final res = await AuthService.signOutToGuest(widget.progressController);
    if (!mounted) return;
    setState(() {
      _authLoading = false;
      _notice = res.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.progressController,
      builder: (context, _) {
        final progress = widget.progressController.progress;
        final profile = progress.profile;
        final stats = progress.stats;
        final favKey = stats.favoriteFusionKey;
        final favFusion = favKey != null ? FusionsCatalog.all[favKey] : null;
        final favCount = favKey != null ? (stats.fusionUsageCounts[favKey] ?? 0) : 0;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              '👤 Profil & İstatistikler',
              style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w900),
            ),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 480.w),
              child: ListView(
                padding: EdgeInsets.all(14.r),
                children: [
                  // 1. Identity & Level Card
                  Container(
                    padding: EdgeInsets.all(14.r),
                    decoration: BoxDecoration(
                      color: AlchemyTheme.stoneCard,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: AlchemyTheme.alchemyGold.withAlpha(160),
                        width: 1.5.r,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 52.w,
                              height: 52.h,
                              decoration: BoxDecoration(
                                color: AlchemyTheme.obsidianBg,
                                borderRadius: BorderRadius.circular(14.r),
                                border: Border.all(
                                  color: AlchemyTheme.alchemyGold,
                                  width: 1.8.r,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  profile.avatarIcon,
                                  style: TextStyle(fontSize: 28.sp),
                                ),
                              ),
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6.w,
                                    runSpacing: 4.h,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        profile.displayName,
                                        style: TextStyle(
                                          fontSize: 15.sp,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 7.w,
                                          vertical: 2.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: profile.isGuest
                                              ? AlchemyTheme.mysticPurple
                                                    .withAlpha(45)
                                              : AlchemyTheme.venomEmerald
                                                    .withAlpha(40),
                                          borderRadius: BorderRadius.circular(
                                            99.r,
                                          ),
                                        ),
                                        child: Text(
                                          profile.isGuest
                                              ? 'MİSAFİR'
                                              : 'GOOGLE ✓',
                                          style: TextStyle(
                                            fontSize: 10.sp,
                                            fontWeight: FontWeight.w900,
                                            color: profile.isGuest
                                                ? const Color(0xFFE9D5FF)
                                                : AlchemyTheme.venomEmerald,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 4.h),
                                  Text(
                                    '${progress.leagueTier.icon} ${progress.leagueTier.name} • ${profile.elo} ELO • Sv.${profile.level} • 🪙${progress.gold}',
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: AlchemyTheme.mutedAsh,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10.h),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99.r),
                          child: LinearProgressIndicator(
                            value: profile.levelProgress,
                            minHeight: 7.h,
                            backgroundColor: AlchemyTheme.obsidianBg,
                            color: AlchemyTheme.alchemyGold,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          'Seviye XP: ${profile.xpInCurrentLevel} / ${PlayerProfile.xpPerLevel}',
                          style: TextStyle(
                            fontSize: 10.5.sp,
                            color: AlchemyTheme.mutedAsh,
                          ),
                        ),
                        SizedBox(height: 12.h),

                        // Avatar Picker
                        Wrap(
                          spacing: 6.w,
                          runSpacing: 6.h,
                          children: [
                            for (final av in PlayerProfile.availableAvatars)
                              InkWell(
                                onTap: () => widget.progressController
                                    .updateProfile(avatarIcon: av),
                                borderRadius: BorderRadius.circular(10.r),
                                child: Container(
                                  width: 36.w,
                                  height: 36.h,
                                  decoration: BoxDecoration(
                                    color: AlchemyTheme.obsidianBg,
                                    borderRadius: BorderRadius.circular(10.r),
                                    border: Border.all(
                                      color: profile.avatarIcon == av
                                          ? AlchemyTheme.alchemyGold
                                          : AlchemyTheme.stoneBorder,
                                      width: profile.avatarIcon == av
                                          ? 1.8.r
                                          : 1.r,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      av,
                                      style: TextStyle(fontSize: 18.sp),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        SizedBox(height: 10.h),

                        // Username Editor
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _nameCtrl,
                                maxLength: 18,
                                decoration: InputDecoration(
                                  hintText: 'Oyuncu adı',
                                  counterText: '',
                                  filled: true,
                                  fillColor: AlchemyTheme.obsidianBg,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 10.w,
                                    vertical: 8.h,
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
                              onPressed: _saveName,
                              style: FilledButton.styleFrom(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12.w,
                                  vertical: 10.h,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                'Kaydet',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12.h),

                  // 2. Guest -> Google Account Linking Card
                  Container(
                    padding: EdgeInsets.all(14.r),
                    decoration: BoxDecoration(
                      color: AlchemyTheme.stoneCard,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: profile.isGuest
                            ? AlchemyTheme.mysticPurple
                            : AlchemyTheme.venomEmerald,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.isGuest
                              ? '🔐 Hesabını Güvenceye Al (Google)'
                              : '✅ Google Hesabı Bağlı',
                          style: TextStyle(
                            fontSize: 13.5.sp,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          profile.isGuest
                              ? 'Şu an Misafir olarak oynuyorsun. Google hesabını bağlarsan açtığın kartlar, Füzyon Kodeksi ve istatistiklerin kaybolmadan buluta yedeklenir.'
                              : 'Bağlı hesap: ${profile.googleEmail ?? profile.userId}',
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            color: AlchemyTheme.mutedAsh,
                          ),
                        ),
                        SizedBox(height: 10.h),
                        SizedBox(
                          width: double.infinity,
                          child: profile.isGuest
                              ? FilledButton.icon(
                                  onPressed: _authLoading ? null : _linkGoogle,
                                  icon: const Icon(Icons.login_rounded),
                                  label: const Text('Google Hesabını Bağla'),
                                )
                              : OutlinedButton.icon(
                                  onPressed: _authLoading ? null : _signOut,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AlchemyTheme.emberRed,
                                    side: const BorderSide(
                                      color: AlchemyTheme.emberRed,
                                    ),
                                  ),
                                  icon: const Icon(Icons.logout_rounded),
                                  label: const Text('Çıkış Yap (Misafir)'),
                                ),
                        ),
                      ],
                    ),
                  ),

                  if (_notice != null) ...[
                    SizedBox(height: 10.h),
                    Container(
                      padding: EdgeInsets.all(10.r),
                      decoration: BoxDecoration(
                        color: AlchemyTheme.stoneCard,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: AlchemyTheme.alchemyGold),
                      ),
                      child: Text(
                        _notice!,
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],

                  SizedBox(height: 16.h),
                  Text(
                    'MAÇ İSTATİSTİKLERİ',
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w800,
                      color: AlchemyTheme.mutedAsh,
                      letterSpacing: 0.8,
                    ),
                  ),
                  SizedBox(height: 8.h),

                  // 3. 2x3 Match Stats Grid
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8.h,
                    crossAxisSpacing: 8.w,
                    childAspectRatio: 1.22,
                    children: [
                      _StatTile(
                        label: 'Maç',
                        value: '${stats.totalMatches}',
                        sub: '${stats.wins}G • ${stats.losses}M',
                      ),
                      _StatTile(
                        label: 'Kazanma',
                        value: '%${stats.winRate.toStringAsFixed(0)}',
                        sub: 'Oran',
                      ),
                      _StatTile(
                        label: 'En İyi Seri',
                        value: '🔥 ${stats.bestWinStreak}',
                        sub: 'Aktif: ${stats.currentWinStreak}',
                      ),
                      _StatTile(
                        label: 'Füzyon',
                        value: '✨ ${stats.totalFusions}',
                        sub: '${progress.discoveredFusions.length}/21 Kodeks',
                      ),
                      _StatTile(
                        label: 'Tuzak',
                        value: '🃏 ${stats.totalTrapsActivated}',
                        sub: 'Açılan',
                      ),
                      _StatTile(
                        label: 'Bulmaca',
                        value: '🧩 ${stats.puzzlesSolved}',
                        sub: 'Çözülen',
                      ),
                    ],
                  ),

                  if (favFusion != null) ...[
                    SizedBox(height: 10.h),
                    Container(
                      padding: EdgeInsets.all(12.r),
                      decoration: BoxDecoration(
                        color: AlchemyTheme.stoneCard,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: AlchemyTheme.alchemyGold.withAlpha(140),
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            favFusion.icon,
                            style: TextStyle(fontSize: 26.sp),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'FAVORİ FÜZYONUN',
                                  style: TextStyle(
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w800,
                                    color: AlchemyTheme.alchemyGold,
                                  ),
                                ),
                                Text(
                                  '${favFusion.name} (${favFusion.atk}/${favFusion.hp})',
                                  style: TextStyle(
                                    fontSize: 13.5.sp,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '×$favCount',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w900,
                              color: AlchemyTheme.alchemyGold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  SizedBox(height: 16.h),
                  Text(
                    'SON MAÇLAR (${stats.recentMatches.length})',
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w800,
                      color: AlchemyTheme.mutedAsh,
                      letterSpacing: 0.8,
                    ),
                  ),
                  SizedBox(height: 8.h),

                  if (stats.recentMatches.isEmpty)
                    Container(
                      padding: EdgeInsets.all(14.r),
                      decoration: BoxDecoration(
                        color: AlchemyTheme.stoneCard,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: AlchemyTheme.stoneBorder),
                      ),
                      child: Text(
                        'Henüz tamamlanmış maç yok. İlk düellonu oyna, istatistiklerin burada biriksin!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: AlchemyTheme.mutedAsh,
                        ),
                      ),
                    )
                  else
                    for (final m in stats.recentMatches) ...[
                      _MatchHistoryRow(record: m),
                      SizedBox(height: 6.h),
                    ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.sub,
  });

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(8.r),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AlchemyTheme.stoneBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.sp, color: AlchemyTheme.mutedAsh),
          ),
          SizedBox(height: 2.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w900,
                color: AlchemyTheme.parchmentText,
              ),
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.5.sp, color: AlchemyTheme.mutedAsh),
          ),
        ],
      ),
    );
  }
}

class _MatchHistoryRow extends StatelessWidget {
  const _MatchHistoryRow({required this.record});

  final MatchRecord record;

  @override
  Widget build(BuildContext context) {
    final won = record.winner == MatchWinner.player;
    final tint = won ? AlchemyTheme.venomEmerald : AlchemyTheme.emberRed;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
      decoration: BoxDecoration(
        color: AlchemyTheme.stoneCard,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: tint.withAlpha(130)),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.h),
            decoration: BoxDecoration(
              color: tint.withAlpha(35),
              borderRadius: BorderRadius.circular(6.r),
            ),
            child: Text(
              won ? 'ZAFER' : 'YENİLGİ',
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.w900,
                color: tint,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.opponentName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${record.mode.label} • Tur ${record.turnsPlayed} • ✨${record.fusionsPerformed} • 🃏${record.trapsActivated}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    color: AlchemyTheme.mutedAsh,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 6.w),
          Text(
            '❤️${record.remainingLp}',
            style: TextStyle(
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w800,
              color: AlchemyTheme.mutedAsh,
            ),
          ),
        ],
      ),
    );
  }
}
