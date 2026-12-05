-- 06_supabase_hardening.sql | Enable RLS on the five public application tables.
-- Decision D-17 is accepted. Run only after 00_schema.sql on the intended Supabase project.
-- No policies are created: anon/authenticated API roles cannot access rows until policies exist.
-- Database administrator roles with BYPASSRLS retain their administrative access.
-- This script is safe to re-run; it does not drop data, grants, or policies.

BEGIN;

ALTER TABLE public.members         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.skills          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.member_skills   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.projects        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.project_members ENABLE ROW LEVEL SECURITY;

COMMIT;
