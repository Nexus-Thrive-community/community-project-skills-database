# Decision Log — Community Project & Skills Database v1.0

| Item | Value |
|---|---|
| Version | 1.0 (implementation baseline; integration verification pending) |
| Date | 2026-11-05 |
| Maintained by | Coordinator (per backlog); drafted by the Database Domain Lead |
| Statuses | **Accepted** = recorded as a team decision. **Proposed** = recommended but not yet accepted. **To verify** = depends on a fact that must be checked on the intended Supabase project or in a Prisma spike. |

Record every later change to names, constraints, file order or scope here, in the same pull request that changes the schema.

---

### D-01 Version 1 stays on the five core tables
**Status:** Accepted. **Context:** The backend PRD assumes authentication, roles, deactivation and audit logging, which need extra tables or columns. **Decision:** No authentication, no authorization, no role-based access; the backend performs plain CRUD on the five tables only. **Consequence:** PRD requirements that need more than five tables are listed as gaps G-01 to G-04 in `requirements.md`, not worked around.

### D-02 No project lead
**Status:** Accepted. **Decision:** `projects.created_by_member_id` records the creating member only. `project_members.project_role` is free text with default `member`; there is no allowed-role list and no lead concept. **Consequence:** PRD rules about a project owner or lead (FR-11) do not apply in version 1.

### D-03 Four status values; transitions are the backend's job
**Status:** Accepted. **Decision:** `projects.status` allows `planned`, `active`, `completed`, `paused`, enforced by a `CHECK` constraint on a `TEXT` column (not a PostgreSQL enum). The database does not restrict which value may follow which. **Consequence:** The backend validates changes before writing. A suggested transition table is in the SRS (section 8.7) for the backend and community to approve. In Prisma the column is a plain `String`.

### D-04 Delete behaviour: RESTRICT in the database, ordered cleanup in the backend
**Status:** Accepted (wording interpreted; **please confirm**). **Context:** The decision was "keep both features" in answer to: RESTRICT is final, with the backend handling soft delete. **Decision:** Every foreign key is `ON DELETE RESTRICT`. The backend deletes link rows first, in one transaction, then the parent row. Version 1 has no `is_active` or archive column, so there is no true soft delete; a project is "retired" by setting its status to `paused` or `completed`. **Consequence:** Deleting a member who created projects is blocked until those projects are deleted or their creator is changed (an ordinary update of `created_by_member_id`). Adding soft delete later is gap G-01.

### D-05 PostgreSQL 17 on Supabase; SQL written for 15–17
**Status:** Accepted. **Context:** "Most stable version for our project." **Decision:** Use the PostgreSQL 17 version Supabase provides. The project needs no feature newer than PostgreSQL 15, and the only 15-and-later feature used is `security_invoker` on the view. SQL was run and verified on PostgreSQL 16.15. **Consequence:** If a team member's Supabase project is on 15 or 16, the scripts still work.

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
**Status:** Accepted; **To verify** on the intended project. **Context:** Supabase exposes tables in the `public` schema through its Data API, which is reachable with the project's public key. **Decision:** `sql/06_supabase_hardening.sql` enables Row Level Security on all five tables with no policies, so `anon` and `authenticated` API roles cannot access rows. The backend connects with a privileged database role. **Consequence:** After running it, check Supabase Security Advisor and verify the backend connection. Kept out of `00_schema.sql` so the core schema stays plain PostgreSQL.

### D-18 One shared Supabase database, connection string shared privately
**Status:** Accepted (shared database); alternative **Proposed**. **Decision:** The Database Domain Lead creates one Supabase project. The connection string is given to teammates privately (password manager or direct message), never in GitHub, issues or pull requests, and each developer puts it in their own `.env`. **Risk:** Backend testing can change or delete other people's rows. **Alternative:** each developer creates their own free Supabase project and runs the same scripts, which removes the collision risk at the cost of nine more setups. Decide before the backend starts writing tests.

### D-19 Use the Supabase Session pooler connection
**Status:** Accepted. **Decision:** `DATABASE_URL` is the Session pooler string (port 5432). **Reason:** It works over IPv4, which university networks often require, and supports prepared statements and Prisma's migration and introspection commands; Supabase's Prisma guide recommends a single session-pooler URL for server-based deployments. The direct connection needs IPv6 unless a paid add-on is bought; the transaction pooler (port 6543) is for serverless functions. **Consequence:** One variable, one URL.

### D-20 Naming conventions
**Status:** Accepted. **Decision:** Database: `snake_case`, plural tables, constraint prefixes `pk_ fk_ uq_ ck_`, index prefix `ix_`. Prisma: `PascalCase` singular models, `camelCase` fields, explicit `@map` / `@@map` and constraint names matching the database. **Consequence:** Full mapping table in the SRS, section 8.2.

### D-21 Scripts are not re-runnable and never drop data
**Status:** Accepted. **Decision:** `00_schema.sql` uses plain `CREATE` statements without `IF NOT EXISTS` and without `DROP`. Running it a second time fails with "already exists" and changes nothing. **Consequence:** A way to reset the shared test database (for example a dev-only reset script kept outside `00_schema.sql`) is still needed and is open item OI-2 in the SRS.
