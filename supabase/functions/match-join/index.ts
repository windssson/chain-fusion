import {
  corsHeaders,
  createAdminClient,
  jsonResponse,
  requireAuthedUserId,
  shuffleDeck,
} from "../_shared/supabase.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const userId = await requireAuthedUserId(req);
  if (!userId) return jsonResponse({ error: "Unauthorized" }, 401);

  const { room_code, deck } = await req.json();
  if (!Array.isArray(deck) || deck.length < 12 || deck.length > 20) {
    return jsonResponse({ error: "Geçersiz deste." }, 400);
  }

  const admin = createAdminClient();
  let query = admin
    .from("matches")
    .select("*")
    .eq("status", "waiting")
    .neq("player1_id", userId)
    .limit(1);

  if (room_code) {
    query = query.eq("room_code", String(room_code).trim().toUpperCase());
  } else {
    query = query.eq("mode", "ranked").order("created_at", { ascending: true });
  }

  const { data: rows, error: findErr } = await query;
  if (findErr || !rows || rows.length === 0) {
    return jsonResponse({ error: "Uygun açık oda bulunamadı." }, 404);
  }

  const match = rows[0];
  const shuffled = shuffleDeck(deck as string[]);
  // Player 2 starts with 3 cards and draws 4th on Turn 1 for Turn 1 fairness
  const hand = shuffled.splice(0, 3);

  const nextPublic = {
    ...(match.public_state ?? {}),
    player2: {
      lp: 20,
      handCount: hand.length,
      units: [null, null, null],
      trapSlots: [false, false],
    },
  };

  const { error: secretErr } = await admin.from("match_secrets").insert({
    match_id: match.id,
    user_id: userId,
    hand_cards: hand,
    deck_cards: shuffled,
    hidden_traps: [null, null],
  });
  if (secretErr) return jsonResponse({ error: secretErr.message }, 500);

  const deadline = new Date(Date.now() + 35_000).toISOString();
  const { error: updErr } = await admin
    .from("matches")
    .update({
      player2_id: userId,
      status: "active",
      public_state: nextPublic,
      action_deadline: deadline,
      updated_at: new Date().toISOString(),
    })
    .eq("id", match.id)
    .eq("status", "waiting");

  if (updErr) return jsonResponse({ error: updErr.message }, 500);

  await admin.from("match_events").insert({
    match_id: match.id,
    seq: 1,
    payload: { type: "match_started", player1_id: match.player1_id, player2_id: userId },
  });

  return jsonResponse({
    match_id: match.id,
    room_code: match.room_code,
    status: "active",
  });
});
