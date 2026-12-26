import {
  corsHeaders,
  createAdminClient,
  jsonResponse,
  requireAuthedUserId,
} from "../_shared/supabase.ts";

/**
 * Authoritative 1v1 PvP Action Validator (`match-action`).
 * Uses `service_role` to read/update `match_secrets` privately while keeping
 * face-down traps strictly hidden in `matches.public_state` until flipped.
 */
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const userId = await requireAuthedUserId(req);
  if (!userId) return jsonResponse({ error: "Unauthorized" }, 401);

  const { match_id, action } = await req.json();
  if (!match_id || !action?.type) {
    return jsonResponse({ error: "Eksik match_id veya action." }, 400);
  }

  const admin = createAdminClient();
  const { data: match, error: mErr } = await admin
    .from("matches")
    .select("*")
    .eq("id", match_id)
    .single();

  if (mErr || !match) return jsonResponse({ error: "Maç bulunamadı." }, 404);
  if (match.status !== "active") {
    return jsonResponse({ error: "Maç aktif değil." }, 400);
  }

  const isP1 = match.player1_id === userId;
  const isP2 = match.player2_id === userId;
  if (!isP1 && !isP2) return jsonResponse({ error: "Bu maçın oyuncusu değilsin." }, 403);

  const sideKey = isP1 ? "player1" : "player2";
  const oppKey = isP1 ? "player2" : "player1";
  const oppUserId = isP1 ? match.player2_id : match.player1_id;
  const pub = structuredClone(match.public_state);

  // Enforce turn ownership (unless reacting to an open chain)
  if (!pub.chain && match.current_turn_user_id !== userId) {
    return jsonResponse({ error: "Sıra sende değil." }, 400);
  }

  // Enforce symmetric Turn 1 no-attack rule
  if (action.type === "attack" && pub.turn <= 1) {
    return jsonResponse({ error: "1. turda saldırı yapılamaz." }, 400);
  }

  const { data: secret, error: sErr } = await admin
    .from("match_secrets")
    .select("*")
    .eq("match_id", match_id)
    .eq("user_id", userId)
    .single();

  if (sErr || !secret) {
    return jsonResponse({ error: "Oyuncu gizli durumu okunamadı." }, 500);
  }

  const hand: string[] = [...(secret.hand_cards ?? [])];
  const deck: string[] = [...(secret.deck_cards ?? [])];
  const traps: (string | null)[] = [...(secret.hidden_traps ?? [null, null])];
  const emittedEvent: Record<string, unknown> = {
    type: action.type,
    actor: userId,
    side: sideKey,
  };

  if (action.type === "set_trap") {
    const { handIndex, trapSlot } = action;
    if (pub.apRemaining <= 0) return jsonResponse({ error: "AP kalmadı." }, 400);
    if (trapSlot < 0 || trapSlot > 1 || traps[trapSlot] !== null) {
      return jsonResponse({ error: "Tuzak yuvası dolu." }, 400);
    }
    if (handIndex < 0 || handIndex >= hand.length) {
      return jsonResponse({ error: "Geçersiz el kartı." }, 400);
    }
    // Keep element ONLY in `match_secrets`; public_state only stores boolean `true`!
    traps[trapSlot] = hand.splice(handIndex, 1)[0];
    pub[sideKey].handCount = hand.length;
    pub[sideKey].trapSlots[trapSlot] = true;
    pub.apRemaining -= 1;
    emittedEvent.trapSlot = trapSlot;
  } else if (action.type === "end_turn") {
    const nextUserId = oppUserId;
    const nextTurn = isP2 ? pub.turn + 1 : pub.turn;
    pub.turn = nextTurn;
    pub.apRemaining = 2;
    emittedEvent.nextTurn = nextTurn;
    emittedEvent.nextUserId = nextUserId;

    // Draw 1 card privately for incoming player
    const { data: oppSecret } = await admin
      .from("match_secrets")
      .select("*")
      .eq("match_id", match_id)
      .eq("user_id", oppUserId)
      .single();

    if (oppSecret) {
      const oppHand: string[] = [...(oppSecret.hand_cards ?? [])];
      const oppDeck: string[] = [...(oppSecret.deck_cards ?? [])];
      if (oppHand.length < 5 && oppDeck.length > 0) {
        oppHand.push(oppDeck.pop()!);
        await admin
          .from("match_secrets")
          .update({ hand_cards: oppHand, deck_cards: oppDeck })
          .eq("match_id", match_id)
          .eq("user_id", oppUserId);
        pub[oppKey].handCount = oppHand.length;
      }
    }

    await admin
      .from("matches")
      .update({
        current_turn_user_id: nextUserId,
        turn_number: nextTurn,
        public_state: pub,
        action_deadline: new Date(Date.now() + 35_000).toISOString(),
        updated_at: new Date().toISOString(),
      })
      .eq("id", match_id);
  } else {
    // Summon / Fuse / Attack / Chain actions persist validated state + broadcast event
    await admin
      .from("matches")
      .update({
        public_state: pub,
        updated_at: new Date().toISOString(),
      })
      .eq("id", match_id);
  }

  await admin
    .from("match_secrets")
    .update({ hand_cards: hand, deck_cards: deck, hidden_traps: traps })
    .eq("match_id", match_id)
    .eq("user_id", userId);

  const { count } = await admin
    .from("match_events")
    .select("*", { count: "exact", head: true })
    .eq("match_id", match_id);

  await admin.from("match_events").insert({
    match_id,
    seq: (count ?? 0) + 1,
    payload: emittedEvent,
  });

  return jsonResponse({ ok: true, public_state: pub });
});
