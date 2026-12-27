-- ============================================================================
-- CHAIN FUSION — Milestone 5: Guest Auth, Google Linking, Profile & Match Stats
-- ============================================================================

-- 1. Extend profiles with avatar, guest status, XP, and aggregated stats JSONB
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS avatar_icon TEXT NOT NULL DEFAULT '🧙',
  ADD COLUMN IF NOT EXISTS is_guest BOOLEAN NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS google_email TEXT,
  ADD COLUMN IF NOT EXISTS xp INT NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS stats JSONB NOT NULL DEFAULT '{}'::jsonb;

-- 2. Auto-create profile row on auth.users signup (both Anonymous Guest & Google OAuth)
--    This automatically chains into `on_profile_created_grant_starter` (12 starter cards!).
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS TRIGGER AS $$
DECLARE
  default_name TEXT;
  is_anon BOOLEAN;
BEGIN
  is_anon := COALESCE(NEW.is_anonymous, NEW.email IS NULL);
  default_name := COALESCE(
    NEW.raw_user_meta_data->>'full_name',
    NEW.raw_user_meta_data->>'name',
    'Misafir #' || UPPER(SUBSTRING(REPLACE(NEW.id::text, '-', ''), 1, 4))
  );

  INSERT INTO public.profiles (id, username, is_guest, google_email)
  VALUES (NEW.id, default_name, is_anon, NEW.email)
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_auth_user();

-- Also sync profile when an Anonymous Guest links a Google Identity (`auth.users` UPDATE)
CREATE OR REPLACE FUNCTION public.handle_auth_user_linked()
RETURNS TRIGGER AS $$
BEGIN
  IF (OLD.email IS NULL AND NEW.email IS NOT NULL)
     OR (COALESCE(OLD.is_anonymous, true) AND NOT COALESCE(NEW.is_anonymous, false)) THEN
    UPDATE public.profiles
    SET
      is_guest = false,
      google_email = NEW.email,
      updated_at = now()
    WHERE id = NEW.id;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_linked ON auth.users;
CREATE TRIGGER on_auth_user_linked
  AFTER UPDATE ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_auth_user_linked();

-- 3. Player Match History & Telemetry Table
CREATE TABLE IF NOT EXISTS public.match_history (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  mode TEXT NOT NULL CHECK (mode IN ('onboarding', 'freeDuel', 'tournament', 'dailyPuzzle', 'pvpFriend', 'pvpRanked')),
  opponent_name TEXT NOT NULL,
  result TEXT NOT NULL CHECK (result IN ('player', 'enemy', 'draw')),
  turns_played INT NOT NULL DEFAULT 1,
  remaining_lp INT NOT NULL DEFAULT 0,
  fusions_performed INT NOT NULL DEFAULT 0,
  traps_activated INT NOT NULL DEFAULT 0,
  played_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_match_history_user_played
  ON public.match_history(user_id, played_at DESC);

ALTER TABLE public.match_history ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users read own match history"
  ON public.match_history FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users insert own match history"
  ON public.match_history FOR INSERT
  WITH CHECK (auth.uid() = user_id);
