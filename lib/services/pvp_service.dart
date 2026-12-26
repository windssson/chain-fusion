import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/engine/models/element_type.dart';
import 'supabase_service.dart';

class PvpRoomResult {
  const PvpRoomResult({
    this.matchId,
    this.roomCode,
    this.status,
    this.error,
  });

  final String? matchId;
  final String? roomCode;
  final String? status;
  final String? error;

  bool get isOk => error == null && matchId != null;
}

/// Client wrapper for Supabase 1v1 PvP Edge Functions (`match-create`,
/// `match-join`, `match-action`) and Realtime `match_events` stream.
class PvpService {
  PvpService._();

  static Future<PvpRoomResult> createMatch({
    required String mode, // 'friend' | 'ranked'
    required List<ElementType> deck,
  }) async {
    final client = SupabaseService.client;
    if (client == null) {
      return const PvpRoomResult(
        error:
            'Supabase bağlı değil (offline mod). `--dart-define=SUPABASE_URL=...` ile bağla.',
      );
    }

    try {
      final res = await client.functions.invoke(
        'match-create',
        body: {
          'mode': mode,
          'deck': deck.map((e) => e.id).toList(),
        },
      );
      final data = Map<String, dynamic>.from(res.data as Map);
      if (data['error'] != null) {
        return PvpRoomResult(error: data['error'].toString());
      }
      return PvpRoomResult(
        matchId: data['match_id']?.toString(),
        roomCode: data['room_code']?.toString(),
        status: data['status']?.toString(),
      );
    } catch (e) {
      return PvpRoomResult(error: 'Oda oluşturulamadı: $e');
    }
  }

  static Future<PvpRoomResult> joinMatch({
    String? roomCode,
    required List<ElementType> deck,
  }) async {
    final client = SupabaseService.client;
    if (client == null) {
      return const PvpRoomResult(
        error: 'Supabase bağlı değil (offline mod).',
      );
    }

    try {
      final res = await client.functions.invoke(
        'match-join',
        body: {
          if (roomCode != null && roomCode.trim().isNotEmpty)
            'room_code': roomCode.trim().toUpperCase(),
          'deck': deck.map((e) => e.id).toList(),
        },
      );
      final data = Map<String, dynamic>.from(res.data as Map);
      if (data['error'] != null) {
        return PvpRoomResult(error: data['error'].toString());
      }
      return PvpRoomResult(
        matchId: data['match_id']?.toString(),
        roomCode: data['room_code']?.toString(),
        status: data['status']?.toString(),
      );
    } catch (e) {
      return PvpRoomResult(error: 'Odaya katılınamadı: $e');
    }
  }

  static Future<String?> submitAction({
    required String matchId,
    required Map<String, dynamic> action,
  }) async {
    final client = SupabaseService.client;
    if (client == null) return 'Supabase bağlı değil.';
    try {
      final res = await client.functions.invoke(
        'match-action',
        body: {
          'match_id': matchId,
          'action': action,
        },
      );
      final data = Map<String, dynamic>.from(res.data as Map);
      return data['error']?.toString();
    } catch (e) {
      return 'Hamle gönderilemedi: $e';
    }
  }

  static RealtimeChannel? subscribeToMatchEvents(
    String matchId,
    void Function(Map<String, dynamic> payload) onEvent,
  ) {
    final client = SupabaseService.client;
    if (client == null) return null;

    return client
        .channel('match:$matchId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'match_events',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'match_id',
            value: matchId,
          ),
          callback: (payload) {
            onEvent(Map<String, dynamic>.from(payload.newRecord));
          },
        )
        .subscribe();
  }
}
