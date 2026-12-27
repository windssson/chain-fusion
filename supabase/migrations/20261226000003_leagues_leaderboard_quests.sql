-- ============================================================================
-- CHAIN FUSION — Milestone 6: League Tiers, Leaderboard View, Daily Quests & Rewards
-- ============================================================================

-- 1. Extend profiles with league tier, daily quest progress, login streak, and claimed rewards
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS league_tier TEXT NOT NULL DEFAULT 'bronze',
  ADD COLUMN IF NOT EXISTS login_streak INT NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS last_checkin_date DATE,
  ADD COLUMN IF NOT EXISTS daily_quest_state JSONB NOT NULL DEFAULT '{}'::jsonb,
  ADD COLUMN IF NOT EXISTS claimed_rewards JSONB NOT NULL DEFAULT '[]'::jsonb;

CREATE INDEX IF NOT EXISTS idx_profiles_elo_desc
  ON public.profiles(elo DESC, level DESC);

-- 2. Ranked Seasons table
CREATE TABLE IF NOT EXISTS public.seasons (
  id SERIAL PRIMARY KEY,
  code TEXT UNIQUE NOT NULL,
  title TEXT NOT NULL,
  starts_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  ends_at TIMESTAMPTZ NOT NULL DEFAULT (now() + INTERVAL '30 days'),
  is_active BOOLEAN NOT NULL DEFAULT true
);

INSERT INTO public.seasons (code, title, is_active) VALUES
  ('S1', 'Simya Çağı — Sezon 1', true)
ON CONFLICT (code) DO NOTHING;

ALTER TABLE public.seasons ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public read seasons"
  ON public.seasons FOR SELECT
  USING (true);

-- 3. Public-safe Leaderboard View (never exposes emails or secret data)
CREATE OR REPLACE VIEW public.leaderboard_view AS
SELECT
  p.id,
  COALESCE(p.username, 'Simyacı') AS username,
  p.avatar_icon,
  p.elo,
  p.league_tier,
  p.level,
  COALESCE((p.stats->>'wins')::int, 0) AS wins,
  COALESCE((p.stats->>'losses')::int, 0) AS losses,
  ROW_NUMBER() OVER (ORDER BY p.elo DESC, p.level DESC, p.created_at ASC) AS rank
FROM public.profiles p
ORDER BY p.elo DESC, p.level DESC
LIMIT 100;
