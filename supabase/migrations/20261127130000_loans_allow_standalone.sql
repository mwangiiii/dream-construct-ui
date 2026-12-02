-- =============================================================================
--  loans — allow standalone (firm-wide) rows, mirroring the AP standalone
--  migration 20261123120000_ap_allow_standalone.sql.
--
--  Office overdrafts, corporate credit facilities and other firm-level
--  financing have no single project they belong to. The UI needs to post them
--  without attributing cost to an arbitrary project. accounts_receivable and
--  accounts_payable already allow NULL project_id for the same reason.
--
--  Existing rows are untouched: project_id was NOT NULL, so every current row
--  already carries a project and keeps it. Dropping NOT NULL orphans nothing.
--
--  RLS is deliberately left alone. security.manages_project(NULL) returns
--  false, so standalone rows resolve to finance/admin visibility only —
--  matching what standalone AR and AP already do.
-- =============================================================================


-- ── 1. project_id becomes optional ──────────────────────────────────────────
-- FK and ON DELETE CASCADE stay; this only lifts the NOT NULL.
ALTER TABLE public.loans
  ALTER COLUMN project_id DROP NOT NULL;


-- ── 2. Mirror trigger must skip project-less rows ───────────────────────────
-- job_postings.project_id is NOT NULL and job costing is a per-project ledger,
-- so a standalone loan has no ledger to appear in. Without this guard the
-- mirror INSERT would fail and take the loan insert down with it.
--
-- Re-scoping a row to firm-wide (UPDATE setting project_id = NULL) must also
-- delete the mirror the row previously created, else job costing keeps
-- reporting a cost the loan no longer claims against that project.
--
-- Other semantics from 20260930100400_mirror_ap_loans_tax_to_job_postings.sql
-- are preserved: mirror amount is interest_portion + fees_and_charges
-- (principal repayment is capital, not P&L).
CREATE OR REPLACE FUNCTION public.mirror_loan_to_job_postings()
RETURNS TRIGGER LANGUAGE plpgsql
SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
  cost_amt  numeric;
  desc_text text;
BEGIN
  IF NEW.project_id IS NULL THEN
    DELETE FROM public.job_postings WHERE loan_id = NEW.id;
    RETURN NEW;
  END IF;

  cost_amt  := COALESCE(NEW.interest_portion, 0) + COALESCE(NEW.fees_and_charges, 0);
  desc_text := 'Loan: ' || COALESCE(NEW.lender_name, '')
             || CASE WHEN COALESCE(NEW.facility_ref, '') <> ''
                     THEN ' — ' || NEW.facility_ref ELSE '' END;

  INSERT INTO public.job_postings (
    project_id, phase, stage, description,
    account_code, etims_code,
    budgeted_amount_paid, actual_amount_used, profit_loss, amount,
    source, cost_category, loan_id
  ) VALUES (
    NEW.project_id, NULL, 'Loan Servicing', desc_text,
    NULL, '',
    0, cost_amt, 0, cost_amt,
    'loan', 'financing', NEW.id
  )
  ON CONFLICT (loan_id) WHERE loan_id IS NOT NULL
  DO UPDATE SET
    project_id         = EXCLUDED.project_id,
    description        = EXCLUDED.description,
    actual_amount_used = EXCLUDED.actual_amount_used,
    amount             = EXCLUDED.amount,
    updated_at         = NOW();

  RETURN NEW;
END;
$$;


COMMENT ON COLUMN public.loans.project_id IS
  'Nullable. NULL = standalone firm-wide loan (overdrafts, corporate credit) '
  'that is not attributable to a project — same model as '
  'accounts_payable.project_id. Standalone rows are excluded from job '
  'costing mirrors and from vw_project_cost_incurred.';

COMMENT ON FUNCTION public.mirror_loan_to_job_postings() IS
  'Keeps job_postings in sync with loans. Mirrors the financing cost '
  '(interest_portion + fees_and_charges). Standalone loans '
  '(project_id IS NULL) are not mirrored, and re-scoping a row to standalone '
  'deletes its existing mirror. DELETE cascades via the FK.';
