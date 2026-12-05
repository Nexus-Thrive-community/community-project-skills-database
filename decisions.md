# Decision Log — Community Project & Skills Database v1.0

| Item | Value |
|---|---|
| Version | 1.0 (database implementation baseline; Supabase verification pending) |
| Date | 2026-11-05 |
| Last updated | 2026-12-06 |
| Maintained by | Coordinator (per backlog); drafted by the Database Domain Lead |
| Statuses | **Accepted** = recorded as a team decision. **Proposed** = recommended but not yet accepted. **To verify** = depends on a fact that must be checked on the intended Supabase project. |

Record every later change to names, constraints, file order or scope here, in the same pull request that changes the schema.

---

### D-01 Version 1 stays on the five core tables
**Status:** Accepted. **Context:** The backend PRD assumes authentication, roles, deactivation and audit logging, which need extra tables or columns. **Decision:** No authentication, no authorization, no role-based access; the backend performs plain CRUD on the five tables only. **Consequence:** PRD requirements that need more than five tables are listed as gaps G-01 to G-04 in `requirements.md`, not worked around.

### D-02 No project lead
**Status:** Accepted. **Decision:** `projects.created_by_member_id` records the creating member only. `project_members.project_role` is free text with default `member`; there is no allowed-role list and no lead concept. **Consequence:** PRD rules about a project owner or lead (FR-11) do not apply in version 1.

### D-03 Four status values; transitions are not enforced by the database
**Status:** Accepted. **Decision:** `projects.status` allows `planned`, `active`, `completed`, `paused`, enforced by a `CHECK` constraint on a `TEXT` column (not a PostgreSQL enum). The database does not restrict which value may follow which; transition rules are outside the database scope.

### D-04 Delete behaviour: RESTRICT with explicit dependent-row cleanup
**Status:** Accepted. **Decision:** Every foreign key is `ON DELETE RESTRICT`. Database clients must remove dependent link rows before deleting a parent, within a transaction when the operation spans multiple statements. Version 1 has no `is_active` or archive column; a project can be marked `paused` or `completed`. **Consequence:** Deleting a member who created projects is blocked until those projects are deleted or their creator is changed.

### D-05 PostgreSQL 17 on Supabase; SQL written for 15–17
**Status:** Accepted. **Context:** "Most stable version for our project." **Decision:** Use PostgreSQL 17 for the project. The project needs no feature newer than PostgreSQL 15, and the only 15-and-later feature used is `security_invoker` on the view. The Coordinator confirms the scripts were verified on PostgreSQL 17 on 2026-12-06; earlier test records also document PostgreSQL 16.15 and a team-reported clean run on PostgreSQL 18.6. **Consequence:** PostgreSQL 17 is the accepted compatibility target.

### D-06 Prisma and Supabase are documented as integration artefacts, not as SQL-repository code
**Status:** Accepted; backlog scope change to be acknowledged by the Coordinator. **Context:** Backlog v1.0 lists ORM and hosting as out of scope and says the SQL repository has no package manager or application runtime. **Decision:** The SQL repository stays SQL and documentation only. The Prisma schema, config and client code appear in the SRS appendices and live in the **backend** repository. Supabase hosting is the shared environment for running the scripts. **Consequence:** Nothing in the SQL repository changes shape. The Coordinator should note this decision at DES-04.

### D-07 Prisma ORM 7, plain JavaScript, ESM, driver adapter
**Status:** Accepted for Prisma 7 and JavaScript; generator choice **To verify** (open item OI-1). **Decision:** Backend uses `prisma` and `@prisma/client` 7.x, `@prisma/adapter-pg`, `pg`, `dotenv`, Node.js 20.19 or newer (22 LTS recommended), `"type": "module"`. The generator in the schema is `prisma-client-js` for now, because Prisma documents the newer `prisma-client` generator as emitting TypeScript. **Consequence:** The backend lead runs a ten-minute spike (SRS section 8.3) to confirm the generator choice before writing application code.

### D-08 SQL is the source of truth; Prisma Migrate is not used against the shared database
**Status:** Accepted. **Decision:** Tables are created only by the reviewed SQL scripts. `schema.prisma` is maintained by hand and matches the SQL; `prisma migrate dev` is not run against Supabase. Drift is checked by comparing `prisma db pull` output (printed, not written) with the committed schema. **Consequence:** One owner of the schema (Database team); the PRD's "reviewed migrations" requirement is met by pull requests on the SQL files.

### D-09 Keys are `INTEGER GENERATED ALWAYS AS IDENTITY`
**Status:** Accepted. **Decision:** Integer identity keys, not UUIDs. `ALWAYS` means IDs cannot be supplied or updated. **Consequence:** Seed scripts must not insert IDs (look rows up by natural key). IDs appear as numbers in API paths.

### D-10 Timestamps are `TIMESTAMPTZ` with database defaults
**Status:** Accepted. **Decision:** `joined_at`, `created_at` and `updated_at` use `TIMESTAMPTZ DEFAULT now()`. Prisma maps them to `DateTime @db.Timestamptz(6)`. **Consequence:** No time-zone ambiguity; the backend need not send timestamps.

### D-11 `updated_at` is maintained by the trigger, not by Prisma
**Status:** Accepted. **Decision:** A `BEFORE UPDATE` trigger sets `updated_at` using `clock_timestamp()` (actual wall-clock time, not the transaction start time). `schema.prisma` does not use `@updatedAt`. **Consequence:** `updated_at` is right for updates made by any client, and different statements in one transaction get different times.

### D-12 Blank text is stored as `''`, not `NULL`
**Status:** Accepted. **Decision:** `members.bio` and `projects.description` are `NOT NULL DEFAULT ''`. **Reason:** Avoids the null-versus-omitted ambiguity the PRD warns about (section 8.1). **Consequence:** The backlog says bio "may be blank"; this reads that as an empty string. Reverting to nullable is a one-line change if the team prefers.

### D-13 A project must have a creator
**Status:** Accepted. **Decision:** `projects.created_by_member_id` is `NOT NULL`. **Reason:** Without authentication the backend cannot infer the creator, so it must be supplied; PRD rule "a project must have a valid owner or lead if the data model requires one". **Consequence:** A member who created projects cannot be deleted while those projects exist.

### D-14 Extra integrity checks on text fields
**Status:** Accepted (beyond the backlog's minimum). **Decision:** Names, titles, skill names and roles must not be blank. Emails must be lower-case, trimmed, and contain `@` with text on both sides. **Reason:** Cheap rules that stop the most common bad data and make email uniqueness effectively case-insensitive. **Consequence:** The backend must trim text and lower-case emails before writing, or the database rejects the row (error code 23514).

### D-15 Three supporting indexes in addition to `ix_projects_status`
**Status:** Accepted. **Decision:** Add `ix_member_skills_skill_id`, `ix_project_members_member_id`, `ix_projects_created_by_member_id`. **Reason:** Each covers the "other direction" of a composite key or foreign key that the primary key does not serve; the creator index also speeds up the `RESTRICT` check on member deletes. **Consequence:** Backlog DB-03 is satisfied by `ix_projects_status`; these are optional and can be dropped without breaking anything.

### D-16 The summary view runs with the caller's permissions
**Status:** Accepted. **Decision:** `project_member_summary` is created `WITH (security_invoker = true)` and counts with `LEFT JOIN`, so projects with no team show 0. `member_count` is cast to `integer` so JavaScript receives a number, not a `BigInt`. **Consequence:** Requires PostgreSQL 15 or newer. Prisma accesses the view with `$queryRaw`.

### D-17 Enable Row Level Security on Supabase
**Status:** Accepted; **To verify** on the intended project. **Context:** Supabase exposes tables in the `public` schema through its Data API, which is reachable with the project's public key. **Decision:** `sql/06_supabase_hardening.sql` enables Row Level Security on all five tables with no policies, so `anon` and `authenticated` API roles cannot access rows. **Consequence:** After running it, check Supabase Security Advisor. Kept out of `00_schema.sql` so the core schema stays plain PostgreSQL.

### D-18 One shared Supabase database, connection string shared privately
**Status:** Accepted (shared database); alternative **Proposed**. **Decision:** The Database Domain Lead creates one Supabase project. The connection string is shared privately with authorized database contributors, never in GitHub, issues, or pull requests. **Risk:** Contributors can change or delete each other's test rows. **Alternative:** each contributor creates a separate free Supabase project and runs the same scripts, reducing data collisions at the cost of additional setups.

### D-19 Use the Supabase Session pooler connection
**Status:** Accepted. **Decision:** Use the Supabase Session pooler (port 5432) for team database connections. **Reason:** It works over IPv4, which university networks often require. The direct connection needs IPv6 unless a paid add-on is bought; the transaction pooler (port 6543) is intended for serverless functions. **Consequence:** Use one session-pooler connection string, kept private.

### D-20 Naming conventions
**Status:** Accepted. **Decision:** Use `snake_case`, plural table names, constraint prefixes `pk_ fk_ uq_ ck_`, and index prefix `ix_`. ORM-specific mapping is out of scope under D-22.

### D-21 Scripts are not re-runnable and never drop data
**Status:** Accepted. **Decision:** `00_schema.sql` uses plain `CREATE` statements without `IF NOT EXISTS` and without `DROP`. Running it a second time fails with "already exists" and changes nothing. **Consequence:** A way to reset the shared test database (for example a dev-only reset script kept outside `00_schema.sql`) is still needed and is open item OI-2 in the SRS.

### D-22 Database-only project; backend integration is out of scope
**Status:** Accepted by the Coordinator on 2026-12-06. **Decision:** The project deliverables are the PostgreSQL schema, SQL scripts, checks, database documentation, and Supabase verification. No API, backend application, Prisma setup, or backend integration/handoff is required. Backend-specific material in the original SRS and requirements is historical reference only and is not part of current acceptance. This supersedes backend integration items in D-06 to D-08, D-10, D-11, and D-20 and closes the backend-related open items OI-1 and OI-5. **Remaining database closeout:** review and merge the D-17 script, then verify it on the intended Supabase project.
