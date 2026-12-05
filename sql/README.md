# SQL scripts

This directory contains the PostgreSQL scripts for the Community Project & Skills Database. D-17 is accepted; the current feature branch adds `06_supabase_hardening.sql` to enable Row Level Security (RLS) on the five application tables.

## Run order

Run scripts `00` through `05` and the checks against an empty local PostgreSQL database in this order:

1. `00_schema.sql` — create the five tables, constraints, and indexes.
2. `01_sample_data.sql` — insert fictional sample records.
3. `02_query_examples.sql` — demonstrate the required queries.
4. `03_views.sql` — create the project membership summary view.
5. `04_triggers.sql` — create the `updated_at` trigger.
6. `05_transactions.sql` — demonstrate commit and rollback behavior.
7. `checks/01_data_and_constraints.sql` — verify rejection cases and expected behavior.

After the core schema and hardening script are reviewed and merged, run `06_supabase_hardening.sql` on the intended Supabase project. It enables RLS with no policies, so the `anon` and `authenticated` API roles cannot access table rows until policies are added. Verify that the backend's privileged database connection still works and check Supabase Security Advisor. Do not apply this script to an unrelated Supabase project.

Files `01`, `02`, and `05` include demonstration statements. Read each script's header and the [SRS](../docs/SRS.md) before running it. Do not run scripts against the shared database until changes are reviewed and merged. The SQL team has reported a clean setup and checks run on PostgreSQL 18.6; PostgreSQL 17 compatibility remains to be verified.
