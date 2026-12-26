-- ============================================================================
-- CHAIN FUSION — Initial Supabase Schema (Postgres + RLS + Realtime)
-- ============================================================================

-- 1. Remote Feature Flags & Match Timers (toggle 1v1 PvP without app update)
CREATE TABLE IF NOT EXISTS public.game_settings (
  key TEXT PRIMARY KEY,
  value JSONB NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO public.game_settings (key, value) VALUES
  ('pvp_ranked_enabled', 'false'::jsonb),
  ('pvp_friend_enabled', 'true'::jsonb),
  ('daily_puzzle_enabled', 'true'::jsonb),
  ('pvp_bot_fallback_sec', '15'::jsonb),
  ('turn_timer_sec', '35'::jsonb),
  ('chain_timer_sec', '12'::jsonb),
  ('min_app_version', '"1.0.0"'::jsonb)
ON CONFLICT (key) DO NOTHING;

ALTER TABLE public.game_settings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public read game_settings"
  ON public.game_settings FOR SELECT
  USING (true);

-- 2. Player Profiles (12-card starter deck cap -> unlocks to 16 & 20)
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username TEXT UNIQUE,
  elo INT NOT NULL DEFAULT 1000,
  level INT NOT NULL DEFAULT 1,
  gold INT NOT NULL DEFAULT 0,
  max_deck_size INT NOT NULL DEFAULT 12,
  discovered_fusions JSONB NOT NULL DEFAULT '[]'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can read profiles"
  ON public.profiles FOR SELECT
  USING (true);

CREATE POLICY "Users can update own profile"
  ON public.profiles FOR UPDATE
  USING (auth.uid() = id);

-- 3. Owned Cards (Starter: 4 elements x 3 = 12 cards)
CREATE TABLE IF NOT EXISTS public.player_cards (
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  card_id TEXT NOT NULL,
  owned_count INT NOT NULL DEFAULT 3 CHECK (owned_count >= 0 AND owned_count <= 4),
  PRIMARY KEY (user_id, card_id)
);

ALTER TABLE public.player_cards ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users read own cards"
  ON public.player_cards FOR SELECT
  USING (auth.uid() = user_id);

-- 4. Custom Decks
CREATE TABLE IF NOT EXISTS public.player_decks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL DEFAULT 'Başlangıç Destesi',
  card_ids JSONB NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.player_decks ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users manage own decks"
  ON public.player_decks FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Auto-grant 12 starter cards (Fire, Iron, Shadow, Lightning x3) on new profile
CREATE OR REPLACE FUNCTION public.grant_starter_cards()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.player_cards (user_id, card_id, owned_count) VALUES
    (NEW.id, 'fire', 3),
    (NEW.id, 'iron', 3),
    (NEW.id, 'shadow', 3),
    (NEW.id, 'lightning', 3)
  ON CONFLICT DO NOTHING;

  INSERT INTO public.player_decks (user_id, name, card_ids, is_active) VALUES (
    NEW.id,
    'Başlangıç Destesi (12)',
    '["fire","fire","fire","iron","iron","iron","shadow","shadow","shadow","lightning","lightning","lightning"]'::jsonb,
    true
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_profile_created_grant_starter ON public.profiles;
CREATE TRIGGER on_profile_created_grant_starter
  AFTER INSERT ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.grant_starter_cards();

-- 5. Authoritative 1v1 Matches (ONLY public board state — NO hidden traps!)
CREATE TABLE IF NOT EXISTS public.matches (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  mode TEXT NOT NULL CHECK (mode IN ('ranked', 'friend')),
  room_code TEXT UNIQUE,
  status TEXT NOT NULL DEFAULT 'waiting' CHECK (status IN ('waiting', 'active', 'finished', 'abandoned')),
  player1_id UUID NOT NULL REFERENCES public.profiles(id),
  player2_id UUID REFERENCES public.profiles(id),
  current_turn_user_id UUID,
  turn_number INT NOT NULL DEFAULT 1,
  public_state JSONB NOT NULL DEFAULT '{}'::jsonb,
  winner_id UUID,
  action_deadline TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.matches ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Match participants read public state"
  ON public.matches FOR SELECT
  USING (auth.uid() = player1_id OR auth.uid() = player2_id);

-- Note: No INSERT/UPDATE policies for clients on matches or match_secrets;
-- all match mutations run through Edge Functions with service_role.

-- 6. Secret Hands & Face-Down Traps (Strict RLS prevents opponent peeking)
CREATE TABLE IF NOT EXISTS public.match_secrets (
  match_id UUID NOT NULL REFERENCES public.matches(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  hand_cards JSONB NOT NULL DEFAULT '[]'::jsonb,
  deck_cards JSONB NOT NULL DEFAULT '[]'::jsonb,
  hidden_traps JSONB NOT NULL DEFAULT '[null, null]'::jsonb,
  PRIMARY KEY (match_id, user_id)
);

ALTER TABLE public.match_secrets ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Player reads only own secret cards and traps"
  ON public.match_secrets FOR SELECT
  USING (auth.uid() = user_id);

-- 7. Realtime Match Events Stream
CREATE TABLE IF NOT EXISTS public.match_events (
  id BIGSERIAL PRIMARY KEY,
  match_id UUID NOT NULL REFERENCES public.matches(id) ON DELETE CASCADE,
  seq INT NOT NULL,
  payload JSONB NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_match_events_match_seq
  ON public.match_events(match_id, seq);

ALTER TABLE public.match_events ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Match participants read match events"
  ON public.match_events FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.matches m
      WHERE m.id = match_events.match_id
        AND (m.player1_id = auth.uid() OR m.player2_id = auth.uid())
    )
  );

-- 8. Daily 1-Turn Lethal Puzzles
CREATE TABLE IF NOT EXISTS public.daily_puzzles (
  puzzle_date DATE PRIMARY KEY,
  title TEXT NOT NULL,
  initial_state JSONB NOT NULL,
  par_moves INT NOT NULL DEFAULT 3,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.daily_puzzles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public read daily_puzzles"
  ON public.daily_puzzles FOR SELECT
  USING (true);
