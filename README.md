# Community Project & Skills Database

PostgreSQL database for community members, skills, projects, and project teams. This is a database-only project: the repository contains the schema, SQL scripts, checks, and database documentation. No backend application or API is required.

## Project status

**Core database implementation and PostgreSQL verification are complete.** The Coordinator confirms the scripts were verified on PostgreSQL 17 (2026-12-06); the team also reported a clean run and passing checks on PostgreSQL 18.6. D-17 is accepted, and this branch adds `sql/06_supabase_hardening.sql`. Review and merge that script, then apply it only to the intended Supabase project and verify its Security Advisor results. Backend work is out of scope (D-22).

## Repository contents

```text
.
├── diagrams/                 # ER diagram source and exports
├── docs/                     # Database specification and team documentation
├── sql/
│   └── checks/               # Non-destructive constraint and behavior checks
├── .github/
│   ├── ISSUE_TEMPLATE/
│   └── PULL_REQUEST_TEMPLATE.md
├── decisions.md
└── README.md
```

The five core tables are `members`, `skills`, `member_skills`, `projects`, and `project_members`. See `docs/data-dictionary.md` for the detailed schema contract.

## Team workflow

1. Work from a GitHub issue assigned to one owner.
2. Create one branch per issue. Do not push directly to `main`.
3. Make and review changes in a pull request. The Coordinator reviews schema and run-order changes; every PR has at least one reviewer.
4. Test SQL in a personal Supabase sandbox using fictional data only.
5. Merge only after the acceptance criteria pass and documentation is updated.
6. Build the shared Supabase database from merged `main` only. Keep connection strings and passwords in private `.env` files; never commit or paste them into GitHub.

## SQL run order

For a clean local PostgreSQL setup, run scripts against an empty database in this order:

1. `sql/00_schema.sql`
2. `sql/01_sample_data.sql`
3. `sql/02_query_examples.sql`
4. `sql/03_views.sql`
5. `sql/04_triggers.sql`
6. `sql/05_transactions.sql`
7. `sql/checks/01_data_and_constraints.sql`

After the reviewed core scripts are merged and installed, run `sql/06_supabase_hardening.sql` only on the intended Supabase project. D-17 is accepted. It is safe to rerun; with no policies, RLS blocks `anon` and `authenticated` row access. Check the Supabase Security Advisor after applying it.

The schema and demonstration scripts are not all re-runnable; read each script's header before running it. None of the scripts drops data.

## Documentation

- `docs/SRS.md` — database requirements, SQL specification, and verification results
- `docs/requirements.md` — scope, requirements, use cases, and acceptance criteria
- `docs/data-dictionary.md` — tables, columns, constraints, indexes, and relationships
- `decisions.md` — accepted decisions and items awaiting Coordinator review
- `diagrams/erd.mmd` — ER diagram source

## Getting started

Read `docs/SRS.md`, `docs/data-dictionary.md`, and `decisions.md` before taking a database task. Do not implement items marked Proposed until the Coordinator records the decision. Use only fictional sample records with `@example.com` addresses.
