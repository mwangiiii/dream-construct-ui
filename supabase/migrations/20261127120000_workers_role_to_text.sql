-- =============================================================================
--  workers.role: convert worker_role enum → text
--
--  The product requirement is that the Add Worker form accepts any trade role
--  the user types (dropdown suggestions, not a closed list). The enum type
--  worker_role currently rejects anything outside its ~80 preseeded values and
--  surfaces as a plain insert failure in the UI.
--
--  worker_role is referenced only by this one column (verified by grep over
--  supabase/migrations). Nothing casts to it, no function signatures use it,
--  no trigger or view touches it. So changing the column type is a localised
--  change.
--
--  The enum TYPE is deliberately left in place: it is unused after this
--  ALTER, but dropping it would need to be scheduled separately in case the
--  out-of-repo `add-worker` edge function still references the type name in
--  a cast or allowlist. Dropping an unused type later is harmless; dropping
--  one still referenced by a deployed function is not.
--
--  Safe to re-run: the type cast is a no-op if the column is already text.
-- =============================================================================

ALTER TABLE public.workers
  ALTER COLUMN role TYPE text
  USING role::text;

COMMENT ON COLUMN public.workers.role IS
  'Trade role. Free-text; the UI offers a dropdown of common trades as '
  'suggestions but any string is accepted. Distinct from app_role (system '
  'login roles) — these are tradespeople, not system users.';
