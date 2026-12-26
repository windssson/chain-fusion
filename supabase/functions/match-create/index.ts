import {
  corsHeaders,
  createAdminClient,
  generateRoomCode,
  jsonResponse,
  requireAuthedUserId,
  shuffleDeck,
} from "../_shared/supabase.ts";

const VALID_ELEMENTS = new Set([
  "fire",
  "iron",
  "shadow",
  "lightning",
  "poison",
  "light",
]);

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const userId = await requireAuthedUserId(req);
  if (!userId) return jsonResponse({ error: "Unauthorized" }, 401);

  const { mode = "friend", deck } = await req.json();
  if (mode !== "friend" && mode !== "ranked") {
    return jsonResponse({ error: "Geçersiz maç modu." }, 400);
  }
  if (!Array.isArray(deck) || deck.length < 12 || deck.length > 20) {
    return jsonResponse({ error: "Deste 12 ile 20 kart arasında olmalı." }, 400);
  }
  if (!deck.every((el) => typeof el === "string" && VALID_ELEMENTS.has(el))) {
    return jsonResponse({ error: "Destede geçersiz element kartı var." }, 400);
  }

  const admin = createAdminClient();

  // Check remote feature flag in `game_settings`
  const flagKey = mode === "ranked" ? "pvp_ranked_enabled" : "pvp_friend_enabled";
  const { data: flagRow } = await admin
    .from("game_settings")
    .select("value")
    .eq("key", flagKey)
    .maybeSingle();

  if (flagRow?.value !== true) {
    return jsonResponse(
      { error: `${mode} modu şu anda game_settings üzerinden kapalı.` },
      403,
    );
  }

  const shuffled = shuffleDeck(deck as string[]);
  const hand = shuffled.splice(0, 4);
  const roomCode = mode === "friend" ? generateRoomCode(6) : null;

  const publicState = {
    turn: 1,
    apRemaining: 2,
    player1: { lp: 20, handCount: hand.length, units: [null, null, null], trapSlots: [false, false] },
    player2: { lp: 20, handCount: 0, units: [null, null, null], trapSlots: [false, false] },
    chain: null,
  };

  const { data: match, error: matchErr } = await admin
    .from("matches")
    .insert({
      mode,
      room_code: roomCode,
      status: "waiting",
      player1_id: userId,
      current_turn_user_id: userId,
      turn_number: 1,
      public_state: publicState,
    })
    .select("id, room_code, status")
    .single();

  if (matchErr || !match) {
    return jsonResponse({ error: matchErr?.message ?? "Match insert failed" }, 500);
  }

  // Store private hand & deck in RLS-protected `match_secrets`
  const { error: secretErr } = await admin.from("match_secrets").insert({
    match_id: match.id,
    user_id: userId,
    hand_cards: hand,
    deck_cards: shuffled,
    hidden_traps: [null, null],
  });

  if (secretErr) {
    return jsonResponse({ error: secretErr.message }, 500);
  }

  return jsonResponse({
    match_id: match.id,
    room_code: match.room_code,
    status: match.status,
  });
});
