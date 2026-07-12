-- Fix: handle_new_user() only suppressed conflicts on the `id` primary key.
-- It did not catch a conflict on the separate `email` UNIQUE constraint,
-- which throws "Database error saving new user" during signup if an
-- auth.users row for that email already exists (e.g. a retried/duplicate
-- signup attempt during testing).
--
-- Run this in Supabase SQL Editor to replace the function with one that
-- suppresses ANY conflict, not just id.

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.users (id, email, name, xp, level, streak)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'name', 'User'),
    0,
    1,
    0
  )
  ON CONFLICT DO NOTHING; -- catches conflicts on id OR email, not just id
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Diagnostic: run this first to confirm duplicate emails are the actual cause
-- SELECT email, count(*) FROM auth.users GROUP BY email HAVING count(*) > 1;
