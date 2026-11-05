# Community Project & Skills Database

PostgreSQL database for community members, their skills, projects, and project teams. This repository is the SQL source of truth for the database schema and its supporting scripts. The backend consumes the schema through Prisma; backend application code belongs in the backend repository.

## Project status

**Design review required before implementation.** The SRS and data dictionary are draft v1.0. The Coordinator should record the DES-04 decisions in `decisions.md` before contributors implement schema changes.

## Repository contents

```text
.
├── diagrams/                 # ER diagram source and exports
├── docs/                     # Project handoff documents
├── sql/
│   └── checks/               # Non-destructive constraint and behavior checks
├── .github/
│   ├── ISSUE_TEMPLATE/
│   └── PULL_REQUEST_TEMPLATE.md
├── decisions.md
└── README.md
```

The five planned tables are `members`, `skills`, `member_skills`, `projects`, and `project_members`. See `docs/data-dictionary.md` for the detailed schema contract.

## Team workflow

1. Work from a GitHub issue assigned to one owner.
2. Create one branch per issue. Do not push directly to `main`.
3. Make and review changes in a pull request. The Coordinator reviews schema and run-order changes; every PR has at least one reviewer.
4. Test SQL in a personal Supabase sandbox using fictional data only.
5. Merge only after the acceptance criteria pass and documentation is updated.
6. Build the shared Supabase database from merged `main` only. Keep connection strings and passwords in private `.env` files; never commit or paste them into GitHub.

## SQL run order

After design approval, run scripts against an empty PostgreSQL 15–17 database in this order:

1. `sql/00_schema.sql`
2. `sql/01_sample_data.sql`
3. `sql/02_query_examples.sql`
4. `sql/03_views.sql`
5. `sql/04_triggers.sql`
6. `sql/05_transactions.sql`
7. `sql/06_supabase_hardening.sql` — only after D-17 is approved
8. `sql/checks/01_data_and_constraints.sql`

Scripts `00` through `06` are planned deliverables and may not exist until their issues are assigned and merged. Follow each script's header and the SRS before running it. The schema script is intentionally not re-runnable and contains no `DROP` statements.

## Documentation

- `docs/SRS.md` — requirements and backend handoff
- `docs/requirements.md` — scope, requirements, use cases, and acceptance criteria
- `docs/data-dictionary.md` — tables, columns, constraints, indexes, and relationships
- `decisions.md` — accepted decisions and items awaiting Coordinator review
- `diagrams/erd.mmd` — ER diagram source

## Getting started

Read `docs/SRS.md`, `docs/data-dictionary.md`, and `decisions.md` before taking a database task. Do not implement items marked Proposed until the Coordinator records the decision. Use only fictional sample records with `@example.com` addresses.

