import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame/particles.dart';
import 'package:material_ui/material_ui.dart';

/// Transparent Flame VFX overlay rendered over the Flutter Duel UI.
/// Provides ambient Dark Fantasy alchemy ash/embers and on-demand combat bursts.
class ArenaVfxGame extends FlameGame {
  ArenaVfxGame({int? seed}) : _rng = Random(seed);

  final Random _rng;
  double _emberTimer = 0;

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  void update(double dt) {
    super.update(dt);
    if (size.x <= 0 || size.y <= 0) return;

    _emberTimer += dt;
    if (_emberTimer >= 0.28) {
      _emberTimer = 0;
      _spawnAmbientAsh();
    }
  }

  void _spawnAmbientAsh() {
    final x = _rng.nextDouble() * size.x;
    final y = size.y + 8;
    final driftX = (_rng.nextDouble() - 0.5) * 28;
    final riseY = -28 - _rng.nextDouble() * 44;
    final isGold = _rng.nextDouble() < 0.35;
    final color = isGold
        ? const Color(0x88F59E0B)
        : const Color(0x669333EA);

    add(
      ParticleSystemComponent(
        position: Vector2(x, y),
        particle: AcceleratedParticle(
          lifespan: 3.5 + _rng.nextDouble() * 2.5,
          speed: Vector2(driftX, riseY),
          child: CircleParticle(
            radius: 1.5 + _rng.nextDouble() * 2.0,
            paint: Paint()..color = color,
          ),
        ),
      ),
    );
  }

  /// Triggers an alchemy golden burst at a Flutter screen offset (e.g. Fusion).
  void playFusionBurst(Offset screenOffset) {
    final pos = Vector2(screenOffset.dx, screenOffset.dy);
    add(
      ParticleSystemComponent(
        position: pos,
        particle: Particle.generate(
          count: 26,
          lifespan: 0.65,
          generator: (i) {
            final angle = (i / 26) * pi * 2 + _rng.nextDouble() * 0.2;
            final speed = 70 + _rng.nextDouble() * 140;
            return AcceleratedParticle(
              speed: Vector2(cos(angle) * speed, sin(angle) * speed),
              acceleration: Vector2(0, 120),
              child: CircleParticle(
                radius: 2.5 + _rng.nextDouble() * 2.5,
                paint: Paint()
                  ..color = i.isEven
                      ? const Color(0xFFF59E0B)
                      : const Color(0xFFFDE68A),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Triggers element-colored impact sparks at a Flutter screen offset.
  void playImpactSparks(Offset screenOffset, Color color) {
    final pos = Vector2(screenOffset.dx, screenOffset.dy);
    add(
      ParticleSystemComponent(
        position: pos,
        particle: Particle.generate(
          count: 16,
          lifespan: 0.42,
          generator: (i) {
            final angle = _rng.nextDouble() * pi * 2;
            final speed = 60 + _rng.nextDouble() * 120;
            return AcceleratedParticle(
              speed: Vector2(cos(angle) * speed, sin(angle) * speed),
              child: CircleParticle(
                radius: 2 + _rng.nextDouble() * 2,
                paint: Paint()..color = color,
              ),
            );
          },
        ),
      ),
    );
  }

  /// Triggers a mystic purple shockwave when a face-down trap flips open.
  void playTrapWave(Offset screenOffset) {
    final pos = Vector2(screenOffset.dx, screenOffset.dy);
    add(
      ParticleSystemComponent(
        position: pos,
        particle: Particle.generate(
          count: 20,
          lifespan: 0.5,
          generator: (i) {
            final angle = (i / 20) * pi * 2;
            final speed = 95 + _rng.nextDouble() * 45;
            return AcceleratedParticle(
              speed: Vector2(cos(angle) * speed, sin(angle) * speed),
              child: CircleParticle(
                radius: 2.2,
                paint: Paint()..color = const Color(0xFFC084FC),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Triggers dark ash scatter when a unit is destroyed.
  void playAshScatter(Offset screenOffset) {
    final pos = Vector2(screenOffset.dx, screenOffset.dy);
    add(
      ParticleSystemComponent(
        position: pos,
        particle: Particle.generate(
          count: 18,
          lifespan: 0.6,
          generator: (i) {
            final vx = (_rng.nextDouble() - 0.5) * 90;
            final vy = -35 - _rng.nextDouble() * 75;
            return AcceleratedParticle(
              speed: Vector2(vx, vy),
              acceleration: Vector2(0, 40),
              child: CircleParticle(
                radius: 2.0 + _rng.nextDouble() * 1.8,
                paint: Paint()..color = const Color(0xBB9B95A8),
              ),
            );
          },
        ),
      ),
    );
  }
}
