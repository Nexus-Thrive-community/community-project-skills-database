# SQL scripts

This directory will contain the reviewed PostgreSQL scripts for the Community Project & Skills Database. Implementation starts after the Coordinator records the required design decisions from review DES-04.

## Planned run order

Run against an empty PostgreSQL 15–17 database in this order:

1. `00_schema.sql` — create the five tables, constraints, and indexes.
2. `01_sample_data.sql` — insert fictional sample records.
3. `02_query_examples.sql` — demonstrate the required queries.
4. `03_views.sql` — create the project membership summary view.
5. `04_triggers.sql` — create the `updated_at` trigger.
6. `05_transactions.sql` — demonstrate commit and rollback behavior.
7. `06_supabase_hardening.sql` — enable Row Level Security only after D-17 is approved.
8. `checks/01_data_and_constraints.sql` — verify rejection cases and expected behavior.

Files `01`, `02`, and `05` include demonstration statements. Read each script's header and the [SRS](../docs/SRS.md) before running it. Do not run scripts against the shared database until changes are reviewed and merged.
