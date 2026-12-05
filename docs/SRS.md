# Software Requirements Specification

## Community Project & Skills Database — Version 1.0

**Informatics Community — Database Domain**

| Document control | |
|---|---|
| Document | Database requirements and delivery specification |
| Version / status | 1.0 — database-only implementation baseline |
| Date | 2026-11-05 |
| Last updated | 2026-12-06 |
| Prepared by | Database Domain Lead |
| Audience | Database team (Database Designer, PostgreSQL Developer, SQL Developer) and Coordinator |
| Inputs | Database Backlog v1.0; accepted scope decisions recorded in `decisions.md` |
| Companion files | `requirements.md`, `data-dictionary.md`, `decisions.md`, `diagrams/erd.mmd` |
| Current scope | Database-only delivery; backend material below is retained as historical reference under D-22 |
| Approval needed | D-17 is accepted; RLS verification on the intended Supabase project remains open |

# 1. Introduction

## 1.1 Purpose

This document specifies the PostgreSQL database, its SQL scripts, constraints, verification, and Supabase setup for the Community Project & Skills Database. The Coordinator has set the project scope to database-only; backend application and API work are not required (D-22).

## 1.2 Scope

Version 1 delivers five PostgreSQL tables (`members`, `skills`, `member_skills`, `projects`, `project_members`), indexes, a view, a trigger, sample data, query examples, transaction behavior, constraint checks, and optional Supabase RLS hardening.

Version 1 has **no** authentication, authorization, roles, API, or project-lead concept. Full database scope is in Appendix A.

## 1.3 How to read this document

| If you are… | Read |
|---|---|
| Database team member | Sections 2 to 7, 9 to 11, Appendices A to D and F |
| Coordinator | Sections 2, 9 to 11 and Appendix C |

## 1.4 Definitions

| Term | Meaning |
|---|---|
| CRUD | Create, read, update, delete. |
| ERD | Entity relationship diagram. |
| FK / PK | Foreign key / primary key. |
| RESTRICT | A foreign-key rule that refuses to delete a row while other rows reference it. |
| SQLSTATE | The five-character error code PostgreSQL returns with an error (for example `23505`). |
| Session pooler | Supabase connection endpoint on port 5432 that works over IPv4 and keeps one database session per client connection. |
| RLS | Row Level Security, PostgreSQL policies controlling which rows a database role can access. |

## 1.5 References

1. *Community Project & Skills Database — Developer Backlog v1.0* (the "backlog").
2. Supabase documentation: "Connect to your database" and Row Level Security guides.

## 1.6 Identifier scheme

`UC-` use case · `DBR-` database requirement · `NFR-` non-functional requirement · `A-` assumption · `C-` constraint · `G-` gap · `D-` decision · `OI-` open item · `R-` risk. Backlog item IDs (`DES-01`, `DB-02`, …) are quoted as they appear in the backlog.

# 2. Overall description

## 2.1 Context

The deliverable is the database itself: the schema and scripts are maintained in this repository and verified locally and on the intended Supabase project.

```
 Database contributors  ──►  PostgreSQL 17 / Supabase  ──►  schema, data, checks
```

## 2.2 Ownership split

Current ownership split for the database-only project.

| Database team owns |
|---|
| Schema, keys, constraints, indexes, views, triggers, SQL files, sample data, ERD, data dictionary, decision log, and database tests |
| Supabase project, database password, connection string distribution, and safe database verification |
| Approving changes to database names, structure, constraints, and run order |

## 2.3 Current scope decisions (2026-12-06)

| Question | Decision | Log |
|---|---|---|
| Authentication and authorization | Not in version 1; stay on the five tables | D-01 |
| Roles and project lead | No database authorization or lead concept; `created_by_member_id` records the creator only | D-02 |
| Status values | All four are accepted; the database checks values but does not enforce transitions | D-03 |
| Delete behaviour | `RESTRICT`; database clients must remove dependent rows before parent rows | D-04 |
| Engine | PostgreSQL 17; Supabase is the intended shared verification platform | D-05 |
| Project scope | Database scripts and documentation only; no API or backend application | D-22 |
| Deliverables | This SRS as PDF and Markdown; separate `requirements.md`, `data-dictionary.md`, `decisions.md` | — |
| Environment | Supabase for everyone; each developer puts the connection URL in a `.env` file | D-18, D-19 |

Assumptions and constraints are in Appendix A, section 3.

# 3. Technology stack and versions

## 3.1 Versions

| Component | Version / policy | Notes |
|---|---|---|
| PostgreSQL | **17.x** as provided by Supabase. The Coordinator confirms the scripts were verified on PostgreSQL 17 on 2026-12-06. | Nothing in this project needs features newer than PostgreSQL 15. |
| Supabase | Hosted platform; free plan is enough for fictional data | Free projects can be paused after a period of inactivity; confirm Supabase's current policy when creating the project (OI-6). |
| `psql` | PostgreSQL 17 client recommended | pgAdmin or Supabase SQL Editor can also run the SQL scripts. |
| ERD tooling | Mermaid source (`erd.mmd`) and draw.io | The backlog names `erd.drawio` and `erd.png`; draw.io can import Mermaid. |

## 3.2 Choosing PostgreSQL 17

The design uses identity columns, `CHECK` constraints, a plain trigger, and a view with `security_invoker` (PostgreSQL 15 and later). PostgreSQL 17 is the accepted target and its script verification is Coordinator-confirmed (D-05).

## 3.3 Retired application stack notes

Prisma and JavaScript setup notes in the original draft are historical only. Application development and ORM integration are out of scope under D-22.

# 4. Data design

## 4.1 Entity relationship diagram

![ER diagram](diagrams/erd.png)

Members and skills form a many-to-many relationship through `member_skills`. Members and projects form a many-to-many relationship through `project_members`. A member also creates projects (one-to-many through `projects.created_by_member_id`).

## 4.2 Relational schema

Notation: **PK** primary key, *FK* foreign key (all `ON DELETE RESTRICT ON UPDATE RESTRICT`), UK unique.

```
members         (member_id PK, full_name, email UK, bio, joined_at)
skills          (skill_id PK, skill_name UK)
member_skills   (member_id PK FK→members, skill_id PK FK→skills)
projects        (project_id PK, title, description, status, created_by_member_id FK→members,
                 created_at, updated_at)
project_members (project_id PK FK→projects, member_id PK FK→members, project_role, joined_at)
```

Column types, defaults, nullability and meanings are in Appendix B. The executable definition is in Appendix D.

## 4.3 Integrity rules in the database

| Rule | Where enforced |
|---|---|
| Required fields | `NOT NULL` on every column |
| No duplicate member email or skill name | `uq_members_email`, `uq_skills_skill_name` |
| No duplicate member–skill or project–member pair | Composite primary keys |
| Valid relationships | Five foreign keys |
| Valid status | `ck_projects_status` |
| Non-blank text, well-formed lower-case email | `ck_*_not_blank`, `ck_members_email_format` (decision D-14) |
| No deleting a referenced row | `ON DELETE RESTRICT` (decision D-04) |
| IDs cannot be forged or changed | `GENERATED ALWAYS AS IDENTITY` |

# 5. Normalization

## 5.1 Starting point

An unnormalised "spreadsheet" row for the club would look like this:

| member_name | email | skills | projects (with role) | project_status |
|---|---|---|---|---|
| Amina | amina@example.com | PostgreSQL, Prisma | Club Website (member), Data Study (member) | active, planned |

Problems (anomalies): several values in one cell; repeating the member's email for every project; updating a skill name in many places; being unable to record a skill that no member has yet; deleting the last member row loses the project.

## 5.2 Steps

| Form | Change made | Result |
|---|---|---|
| First normal form (1NF) | Every cell holds one atomic value; lists of skills and projects become rows; every table gets a primary key. | `members`, `skills`, and link rows instead of comma lists. |
| Second normal form (2NF) | Remove attributes that depend on only part of a composite key. A member's name belongs to the member, a skill's name to the skill, a project's title and status to the project. | Five separate entities. `project_role` and `joined_at` depend on the *pair* (project, member), so they stay in `project_members`. |
| Third normal form (3NF) | Remove attributes that depend on a non-key attribute. The creator's name is not copied into `projects`; only the key `created_by_member_id` is stored. | No attribute determines another non-key attribute in any table. |
| Boyce–Codd normal form (BCNF) | Every determinant must be a candidate key. | Holds, see 5.3. |

## 5.3 Functional dependencies

| Table | Dependencies | Candidate keys |
|---|---|---|
| `members` | `member_id → full_name, email, bio, joined_at`; `email → member_id` | `member_id`, `email` |
| `skills` | `skill_id → skill_name`; `skill_name → skill_id` | `skill_id`, `skill_name` |
| `member_skills` | none beyond the key (no non-key attributes) | `(member_id, skill_id)` |
| `projects` | `project_id → title, description, status, created_by_member_id, created_at, updated_at` | `project_id` |
| `project_members` | `(project_id, member_id) → project_role, joined_at` | `(project_id, member_id)` |

Every determinant above is a candidate key, so all five tables are in BCNF.

## 5.4 Deliberate choices

- **No stored counts.** `member_count` is calculated by the view, so it can never disagree with the team rows.
- **`status` is a checked text column, not a sixth table.** The values are a small closed set and the backlog fixes the table count at five.
- **`project_role` is free text.** A roles table is out of scope in version 1. A database client that needs consistent values should use an agreed list.
- **Case-sensitive skill names.** `Python` and `python` would be two skills. Callers that need case-insensitive matching must normalize casing before insert.

# 6. Database features

## 6.1 Index — `ix_projects_status`

Supports the status-filtered project list:

```sql
SELECT project_id, title, status, created_at
FROM   projects
WHERE  status = 'active'
ORDER  BY created_at DESC;
```

Verified: `EXPLAIN` shows a Bitmap Index Scan on `ix_projects_status` for this query, on a table of a few rows and on a 50 000-row table where the status value is rare. PostgreSQL may still choose a sequential scan on very small tables or when most rows match; that is normal.

## 6.2 View — `project_member_summary`

Columns: `project_id`, `title`, `status`, `member_count`. Every project appears; those with no team rows show `0`.

```sql
SELECT * FROM project_member_summary ORDER BY project_id;
```

## 6.3 Trigger — `trg_projects_set_updated_at`

Fires `BEFORE UPDATE` on each `projects` row and sets `updated_at := clock_timestamp()`. A client cannot choose the value: an explicit `UPDATE projects SET updated_at = '2000-01-01'` is overwritten. To inspect:

```sql
SELECT project_id, status, updated_at FROM projects WHERE project_id = 1;
UPDATE projects SET status = 'active' WHERE project_id = 1;
SELECT project_id, status, updated_at FROM projects WHERE project_id = 1;  -- updated_at is later
```

`clock_timestamp()` is used instead of `now()` because `now()` returns the start time of the transaction; with several statements in one transaction (which the Supabase SQL Editor may group together) the change would not be visible. Decision D-11.

## 6.4 Transaction — project plus first team row

Commit path (both rows or neither):

```sql
BEGIN;
WITH new_project AS (
    INSERT INTO projects (title, description, status, created_by_member_id)
    VALUES ('Intro to SQL Workshop', 'Fictional example project', 'planned',
            (SELECT member_id FROM members WHERE email = 'amina@example.com'))
    RETURNING project_id, created_by_member_id
)
INSERT INTO project_members (project_id, member_id)
SELECT project_id, created_by_member_id FROM new_project;
COMMIT;
```

Rollback path: the second insert refers to a member that does not exist, PostgreSQL rejects it, and `ROLLBACK` discards the first insert too.

```sql
BEGIN;
INSERT INTO projects (title, created_by_member_id)
VALUES ('Ghost Project', (SELECT member_id FROM members WHERE email = 'amina@example.com'));
INSERT INTO project_members (project_id, member_id)
VALUES (currval(pg_get_serial_sequence('projects', 'project_id')), 999999);  -- fails: no such member
ROLLBACK;
SELECT count(*) FROM projects WHERE title = 'Ghost Project';  -- 0
```

Note: a failed or rolled-back insert still uses up an identity number, so IDs can have gaps.

# 7. Database environment and Supabase

## 7.1 Who does what

| Role | Task |
|---|---|
| Database Domain Lead | Owns the intended Supabase project, runs the reviewed SQL scripts, and shares connection details privately with database contributors. |
| Database contributors | Use local PostgreSQL or the intended Supabase project to run and verify scripts. |
| Everyone | Never commits or posts connection strings, passwords, or real personal data. |

## 7.2 Database Domain Lead: one-time setup

1. Create a Supabase project (suggested name `informatics-community-db`). Choose the region nearest the team and generate a strong database password; store it in a password manager.
2. In the project settings, note the PostgreSQL version (target 17.x; 15 and 16 also work).
3. Open **Connect** in the dashboard and copy the **Session pooler** connection string (port 5432). Replace the password placeholder.
4. Run the merged SQL scripts in order: `00_schema.sql`, `01_sample_data.sql`, `02_query_examples.sql`, `03_views.sql`, `04_triggers.sql`, and `05_transactions.sql`; run `checks/01_data_and_constraints.sql` after setup.
5. D-17 is accepted. After the hardening script is reviewed and merged, run it on the intended Supabase project, then open Security Advisor and confirm it reports no exposed tables.
6. Check the result with the queries in section 6 and the verification table in Appendix F.
7. Share the connection string privately only with authorized database contributors who need it.

Scripts can also be run from a terminal: `psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f sql/00_schema.sql`. If the SQL Editor wraps a script in its own transaction, run `05_transactions.sql` with `psql` instead (OI-6).

## 7.3 Database contributor setup

1. Install PostgreSQL 17 or use pgAdmin/Supabase SQL Editor.
2. Connect to a disposable local test database or to the intended Supabase project.
3. Run the scripts in the documented order and save the PostgreSQL version and result of each check.

If the database password contains special characters (`@ : / ? # %`), URL-encode them in the connection string.

## 7.4 Connection types

| Type | Port | Network | Use here |
|---|---|---|---|
| Direct | 5432 | IPv6 only unless the paid IPv4 add-on is bought | Not recommended; fails on IPv4-only networks. |
| **Session pooler** | **5432** | **IPv4** | **Recommended (D-19).** Use for team connections from psql or pgAdmin. |
| Transaction pooler | 6543 | IPv4 | Intended for serverless applications; not needed for this SQL project. |

## 7.5 Security rules

- `.env` is git-ignored; `.env.example` holds placeholders only (backlog rule: no secrets in GitHub).
- If a connection string is ever committed or posted, reset the database password in Supabase at once and tell the team.
- Use fictional data only; the database is a test environment.
- Keep database roles and credentials private; do not grant broad access to public client roles.
- Row Level Security script `06_supabase_hardening.sql` (decision D-17) keeps Supabase's public Data API from exposing the tables.

## 7.6 Database connection troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Timeout or "can't reach `db.<ref>.supabase.co`" | Direct connection needs IPv6 | Use the Session pooler string. |
| "prepared statement … already exists" | Transaction pooler used for a persistent session | Use the Session pooler string. |
| "password authentication failed" | Wrong password or unencoded special character | Re-copy the string; URL-encode the password; reset it in Supabase if needed. |
| "relation … already exists" when running a script | Script already run | Expected (NFR-08). Do not re-run schema scripts on a populated database. |

# 8. Backend integration (out of scope)

The original API and Prisma integration text has been retired under D-22. No backend work or acceptance criteria remain in the database project.

# 9. Quality and verification

| Layer | How |
|---|---|
| Database constraints | The `sql/checks/` script, with the expected results in Appendix F. Run after every schema change. |
| Trigger, view, transaction | Statements in section 6; expected results in Appendix F. |
| Backend data access | Out of scope under D-22. |
| Documentation | Review DB-04: ERD, data dictionary, and SQL use identical database names. |

Verification evidence: the SQL in Appendix D was previously run on PostgreSQL 16.15. The team also reported a clean setup on PostgreSQL 18.6 on 2026-12-05, with all 21 rejection cases and the behavior checks passing; the trigger, view, commit, and rollback examples were exercised. The Coordinator confirms PostgreSQL 17 verification on 2026-12-06. **Still to verify:** apply RLS and check Security Advisor on the intended Supabase project.

# 10. Delivery plan and database closeout

| # | Work | Owner | Status |
|---|---|---|---|
| 1 | Record schema decisions and approve D-17 | Coordinator + Database Domain Lead | Decisions recorded; D-17 accepted |
| 2 | Deliver the five-table schema, indexes, sample data, queries, view, trigger, and transaction script | PostgreSQL Developer + SQL Developer | Merged to `main` |
| 3 | Deliver constraint and behavior checks | SQL Developer + Coordinator | Merged; team reported 21/21 rejection checks passing on PostgreSQL 18.6 |
| 4 | Add and review the RLS hardening script | Database team | Added on the current feature branch; review and merge pending |
| 5 | Verify target PostgreSQL 17 compatibility | Database Domain Lead | Coordinator-confirmed complete on 2026-12-06 |
| 6 | Apply RLS on the intended Supabase project and check Security Advisor | Database Domain Lead | Pending |

**Database closeout checklist:** ER diagram · data dictionary · schema and SQL scripts · constraint and behavior checks · accepted decisions · PostgreSQL 17 verification · intended Supabase RLS verification.

Working conventions (branches `feature/DB-01-schema`, one reviewer per PR, no secrets) follow the backlog.

# 11. Risks and open items

| ID | Risk | Mitigation |
|---|---|---|
| R-03 | University networks block IPv6; free projects may pause | Session pooler (D-19); check Supabase's policy; keep the SQL scripts as the way to rebuild |
| R-06 | A connection string leaks | `.env` git-ignored; reset the password immediately; reviewers' PR checklist |

| ID | Open item | Who |
|---|---|---|
| OI-1 | Prisma generator decision | Closed; backend integration is out of scope (D-22) |
| OI-2 | Define a safe reset procedure for the shared test database | Database Domain Lead |
| OI-3 | Confirm delete behavior wording in D-04 | Closed; clarified as RESTRICT with dependent-row cleanup |
| OI-4 | On the intended Supabase project, verify D-17 RLS behavior and Security Advisor results | Database Domain Lead |
| OI-5 | Confirm `schema.prisma` ownership and review | Closed; ORM integration is out of scope (D-22) |
| OI-6 | Confirm on the real project: PostgreSQL version shown, SQL Editor handling of `BEGIN`/`COMMIT`, free-plan pausing | Database Domain Lead |

# Appendix A — Requirements

Backend API requirements in this original appendix are historical only. D-22 makes them inactive; current acceptance covers database deliverables and Supabase verification.

## A.1 Purpose and scope

A learning-focused PostgreSQL database that stores community members, their skills, projects, and project teams. It is also the test database for the Backend domain's API project, so the schema, rules and connection method are documented for the backend team.

**In scope (version 1)**

- Five tables: `members`, `skills`, `member_skills`, `projects`, `project_members`.
- Keys, constraints, one required index, one view, one trigger, one transaction example.
- Fictional sample data, example queries, and checks.
- Hosted PostgreSQL on Supabase for the whole team, reached by connection string stored in each developer's own `.env` file.
- Handoff documents for the backend team: ER diagram, relational schema, data dictionary, normalization, Prisma ORM mapping, tool versions.

**Out of scope (version 1)**

- Authentication, authorization, roles and permissions. The backend performs plain CRUD operations.
- A project-lead concept. `created_by_member_id` records who created a project and nothing more.
- Extra tables or columns beyond the five tables (for example credentials, audit log, `is_active`, proficiency levels).
- The API, client applications, production deployment, real member data.

Where this scope differs from the backlog (Prisma and hosting were listed there as out of scope for the SQL repository), the difference is recorded in `decisions.md`, entry D-06.

## A.2 Stakeholders

| Stakeholder | Interest |
|---|---|
| Database Domain Lead | Owns this document set and the schema. |
| Database Designer, PostgreSQL Developer, SQL Developer | Deliver design, schema, and SQL examples (backlog roles). |
| Coordinator (project and technical lead) | Approves the design, maintains GitHub, assembles the repository. |
| Backend Domain Lead and developers | Consume the database through Prisma; need a stable contract. |
| Other domains (Frontend, Data and AI, Cyber Security) | No direct dependency in version 1. |

## A.3 Assumptions and constraints

| ID | Statement |
|---|---|
| A-01 | There is no authentication or authorization in version 1; every caller of the backend may perform every operation. |
| A-02 | The database is for education and testing. It holds fictional data only. |
| A-03 | The team shares one hosted Supabase PostgreSQL database unless decision D-18 is changed. |
| A-04 | Backlog names for tables, link-table keys, and status values are fixed. |
| A-05 | The backend uses Prisma ORM 7 with plain JavaScript (no TypeScript). |
| C-01 | No credentials, connection strings, or real personal data are committed to GitHub. |
| C-02 | `sql/00_schema.sql` contains no `DROP` statements that erase data. |
| C-03 | Schema changes after approval go through a GitHub issue, a `decisions.md` entry, and a reviewed pull request. |

## A.4 Use cases

The "actor" in every case is the backend service acting for an API client; there are no user roles.

| ID | Use case | Tables used | Notes |
|---|---|---|---|
| UC-01 | Create, read, update and delete a member | `members` | Email must be unique. |
| UC-02 | Create, read, update and delete a skill in the catalogue | `skills` | Skill name must be unique. |
| UC-03 | Attach a skill to a member, or remove it | `member_skills` | A pair can exist only once. There is nothing to update on a link row. |
| UC-04 | Find members by skill, and list a member's skills | `members`, `skills`, `member_skills` | Backed by `ix_member_skills_skill_id`. |
| UC-05 | Create a project together with its first team row | `projects`, `project_members` | One transaction; both rows or neither. |
| UC-06 | List projects, optionally filtered by status | `projects` | Backed by `ix_projects_status`. |
| UC-07 | Update a project, including its status | `projects` | `updated_at` changes automatically. |
| UC-08 | View a project's team | `project_members`, `members` | |
| UC-09 | Add a member to a project, change their `project_role`, or remove them | `project_members` | A pair can exist only once. |
| UC-10 | Show every project with its member count | view `project_member_summary` | Projects with no team show 0. |
| UC-11 | Delete a member, skill or project | all | Blocked while link rows or created projects exist; the backend removes link rows first, in one transaction. |

## A.5 Database requirements

Priorities follow the backlog: P0 must be complete before implementation, P1 is required for the v1 deliverable.

| ID | Requirement | Priority | Backlog ref |
|---|---|---|---|
| DBR-01 | The database shall contain exactly the five tables listed in section 1, with the names and columns in `data-dictionary.md`. | P0 | DES-01, DB-01 |
| DBR-02 | Every table shall have a primary key; `member_skills` and `project_members` shall use a composite key of their two foreign keys. | P0 | DB-01 |
| DBR-03 | Every relationship shall be enforced by a foreign key. | P0 | DB-02 |
| DBR-04 | `members.full_name` and `members.email` shall be required, and `members.email` shall be unique. | P0 | DB-02 |
| DBR-05 | `skills.skill_name` shall be required and unique. | P0 | DB-02 |
| DBR-06 | `projects.status` shall accept only `planned`, `active`, `completed`, `paused`. | P0 | DB-02 |
| DBR-07 | Foreign keys shall use `RESTRICT`: a member, skill or project referenced by another row cannot be deleted. | P0 | §04 rules |
| DBR-08 | `projects` shall have `created_at` and `updated_at`. | P0 | DB-01 |
| DBR-09 | Index `ix_projects_status` shall exist, and the status-filtered query it supports shall be documented. | P1 | DB-03 |
| DBR-10 | View `project_member_summary` shall return `project_id`, `title`, `status`, `member_count` for every project. | P1 | SQL-03 |
| DBR-11 | A trigger shall set `projects.updated_at` on every `UPDATE` of a project row. | P1 | SQL-04 |
| DBR-12 | A transaction example shall show a project and its first `project_members` row committed together, and a `ROLLBACK` that leaves no partial change. | P1 | SQL-05 |
| DBR-13 | Fictional sample data shall show members with several skills and projects with several members. | P1 | SQL-01 |
| DBR-14 | Query examples shall list all projects, find members by skill, show a project team, and summarise members per project. | P1 | SQL-02 |
| DBR-15 | The scripts shall run in the documented order (`00` to `05`) on an empty database and produce the documented results. | P0 | INT-01, INT-02 |
| DBR-16 | The ER diagram, data dictionary, SQL schema and Prisma schema shall agree on table, column and constraint names. | P0 | DB-04 |
| DBR-17 | The backend team shall receive a Prisma 7 JavaScript mapping, Supabase connection instructions using a `.env` file, tool versions, and the error mapping from database errors to API errors. | P1 | new (this request) |
| DBR-18 | No secrets or real personal data shall be committed. | P0 | Definition of Done |

## A.6 Non-functional requirements

| ID | Requirement |
|---|---|
| NFR-01 | Data integrity rules are enforced by the database itself, not only by application code. |
| NFR-02 | The SQL runs unchanged on PostgreSQL 15, 16 and 17. The recommended runtime is the PostgreSQL 17 version Supabase provides. |
| NFR-03 | Names follow the conventions in `data-dictionary.md` section 1. |
| NFR-04 | A teammate who did not write the scripts can build the database from an empty one by following the README. |
| NFR-05 | Every documented query pattern has index support. No numeric response-time targets are set in version 1; the PRD defers them until expected load is known. |
| NFR-06 | Connection strings live only in git-ignored `.env` files. On Supabase, Row Level Security is enabled on all tables so the public Data API exposes nothing (decision D-17). |
| NFR-07 | Each SQL file has one clear purpose and comments where intent is not obvious. |
| NFR-08 | Re-running `00_schema.sql` on a populated database fails with "already exists" and changes nothing. |

## A.7 What the backend can rely on

- The five tables and constraints exactly as in `data-dictionary.md`.
- Duplicate emails, skill names, member-skill pairs and project-member pairs are rejected by the database.
- Invalid status values, blank required text and badly formed emails are rejected by the database.
- A parent row cannot be deleted while child rows reference it.
- `updated_at` is always correct without the backend setting it.
- Identity IDs are assigned by the database and cannot be changed.

The backend is responsible for: input validation and normalisation (trim text, lower-case email, normalise skill-name casing), status transition rules, ordered cleanup before deletes, transaction boundaries, and mapping database errors to API errors. Details are in the SRS, sections 8 and 9.

## A.8 Coverage of the backend PRD

| PRD requirement | Status in version 1 | How it is met or why not |
|---|---|---|
| FR-01, FR-02 authentication, current user | Not in scope | No credentials or identity tables. |
| FR-03 list and view members | Supported | `members`; no visibility rules. |
| FR-04 update own profile | Supported as plain update | "Own" has no meaning without authentication. |
| FR-05 admin create, update, deactivate members | Partly | Create, update, delete are supported. Deactivation needs an `is_active` column, which version 1 does not have (gap G-01). |
| FR-06 list and view skills | Supported | `skills`. |
| FR-07 add, update, remove member skills | Add and remove | Link rows carry no attributes, so "update" is remove plus add. |
| FR-08 prevent duplicate or invalid member-skill links | Supported | Composite primary key and foreign keys. |
| FR-09 create project with validated fields | Supported | Required fields and `CHECK` on status; creator is required. |
| FR-10 list and filter projects | Supported | `ix_projects_status`. |
| FR-11 only owner or lead updates restricted fields | Not in scope | No roles; no project lead (decision D-02). |
| FR-12 add and remove team members | Supported | `project_members`; no permission model. |
| FR-13 prevent duplicate or invalid assignments | Supported | Composite primary key and foreign keys. |
| FR-14 status transition rules | Backend | Database validates the value only (decision D-03). |
| FR-15 pagination, sorting, filtering | Supported by ordinary queries | Primary-key and listed indexes; no extra database objects. |
| FR-16, FR-17 response format, OpenAPI | Backend only | — |
| FR-18 audit log | Not supported | No audit table (gap G-02); the backend can write application logs. |
| FR-19 search | Supported by ordinary queries | `ILIKE` on text columns; no full-text index in version 1. |
| FR-20 invitations | Not in scope | — |
| Business rule: project has a valid owner | Supported | `created_by_member_id` is required and a foreign key. |
| Business rule: deleting must not silently break records | Supported | `RESTRICT` everywhere. |
| Business rule: multi-step writes in a transaction | Supported | Transactions are available; patterns in the SRS. |
| Section 9/10: least-privilege database account | Recommended | Optional hardening in the SRS; not required for a fictional-data test database. |

**Gaps register**

| ID | Gap | Effect | Possible later change (needs approval) |
|---|---|---|---|
| G-01 | No `is_active` or archive flag on members, skills or projects. | No soft delete; "retire" is not possible except for projects (use `paused` or `completed`). | Add a flag in a v1.1 change. |
| G-02 | No audit table. | No database record of who changed what. | Add an audit table in v1.1. |
| G-03 | No proficiency or experience on member skills. | Backlog excludes it in version 1. | Add columns to `member_skills`. |
| G-04 | Skill-name and email uniqueness are case-sensitive in the database. | Backend must normalise casing; the email check already forces lower-case. | Add a case-insensitive unique index (not expressible in Prisma's schema). |

## A.9 Acceptance criteria

1. The scripts in `sql/` run in order on an empty database with no errors.
2. Every failure case in the SRS verification table (Appendix F) is rejected with the listed error code.
3. `project_member_summary` returns one row per project with the right counts on the sample data.
4. Updating a project row changes `updated_at`.
5. The ROLLBACK example leaves no partial rows.
6. ER diagram, data dictionary, SQL and Prisma schema use the same names (checked in review DB-04).
7. A backend developer can connect with a `.env` file and run the smoke test in the SRS without editing any other file.


# Appendix B — Data dictionary

Prisma model names and fields below are historical mapping notes only. The active database contract is the PostgreSQL schema and SQL scripts.

## B.1 Conventions

| Topic | Rule |
|---|---|
| Table and column names | `snake_case`, tables plural (`members`), link tables named `<a>_<b>` (`member_skills`). |
| Primary keys | `<singular>_id`, `INTEGER GENERATED ALWAYS AS IDENTITY`. The database creates IDs; they cannot be supplied or updated. IDs are not gap-free (a rolled-back or failed insert still consumes a number). |
| Link tables | Composite primary key on the two foreign keys. No surrogate key. |
| Timestamps | `TIMESTAMPTZ` (stored as UTC). Defaults come from the database (`now()`). |
| Text | `TEXT` (no length limits in v1). "Empty" is stored as `''`, not `NULL`. |
| Constraint names | `pk_`, `fk_`, `uq_`, `ck_` prefixes; index names use `ix_`. |
| Deletes | Every foreign key is `ON DELETE RESTRICT ON UPDATE RESTRICT`. Remove link rows before deleting a parent. |
| Prisma | Models are `PascalCase` singular, fields `camelCase`, mapped to the names below with `@map` / `@@map`. |

## B.2 Tables

### B.2.1 `members` — one row per community member (Prisma model `Member`)

| Column | PostgreSQL type | Prisma field | Null | Default | Key / constraint | Meaning |
|---|---|---|---|---|---|---|
| `member_id` | `INTEGER` identity | `memberId Int` | NO | generated | PK `pk_members` | Stable identifier of the member. |
| `full_name` | `TEXT` | `fullName String` | NO | — | `ck_members_full_name_not_blank` | Member's display name. Must contain a non-space character. |
| `email` | `TEXT` | `email String` | NO | — | UNIQUE `uq_members_email`; `ck_members_email_format` | Contact email. Must be lower-case, trimmed, and contain `@` with text on both sides. |
| `bio` | `TEXT` | `bio String` | NO | `''` | — | Short free-text biography. May be blank. |
| `joined_at` | `TIMESTAMPTZ` | `joinedAt DateTime` | NO | `now()` | — | When the member record was created. |

### B.2.2 `skills` — one row per distinct skill (Prisma model `Skill`)

| Column | PostgreSQL type | Prisma field | Null | Default | Key / constraint | Meaning |
|---|---|---|---|---|---|---|
| `skill_id` | `INTEGER` identity | `skillId Int` | NO | generated | PK `pk_skills` | Stable identifier of the skill. |
| `skill_name` | `TEXT` | `skillName String` | NO | — | UNIQUE `uq_skills_skill_name`; `ck_skills_skill_name_not_blank` | Name of the skill (for example `PostgreSQL`). Uniqueness is case-sensitive, so the backend must normalise casing before writing. |

### B.2.3 `member_skills` — which member has which skill (Prisma model `MemberSkill`)

| Column | PostgreSQL type | Prisma field | Null | Default | Key / constraint | Meaning |
|---|---|---|---|---|---|---|
| `member_id` | `INTEGER` | `memberId Int` | NO | — | PK part 1; FK `fk_member_skills_member` → `members.member_id` | The member. |
| `skill_id` | `INTEGER` | `skillId Int` | NO | — | PK part 2; FK `fk_member_skills_skill` → `skills.skill_id` | The skill. |

The pair is the primary key, so the same skill cannot be attached to the same member twice. Version 1 stores no proficiency level (backlog §04). Changing a link means removing it and adding a new one.

### B.2.4 `projects` — one row per project (Prisma model `Project`)

| Column | PostgreSQL type | Prisma field | Null | Default | Key / constraint | Meaning |
|---|---|---|---|---|---|---|
| `project_id` | `INTEGER` identity | `projectId Int` | NO | generated | PK `pk_projects` | Stable identifier of the project. |
| `title` | `TEXT` | `title String` | NO | — | `ck_projects_title_not_blank` | Project title. |
| `description` | `TEXT` | `description String` | NO | `''` | — | Free-text description. May be blank. |
| `status` | `TEXT` | `status String` | NO | `'planned'` | `ck_projects_status` | One of `planned`, `active`, `completed`, `paused` (section 4). |
| `created_by_member_id` | `INTEGER` | `createdByMemberId Int` | NO | — | FK `fk_projects_created_by` → `members.member_id` | The member who created the record. It is a record of authorship only; it grants no rights (no roles in v1). |
| `created_at` | `TIMESTAMPTZ` | `createdAt DateTime` | NO | `now()` | — | When the project record was created. |
| `updated_at` | `TIMESTAMPTZ` | `updatedAt DateTime` | NO | `now()` | maintained by trigger `trg_projects_set_updated_at` | Time of the last change to the row. Always set by the database; any value a client sends is overwritten. |

### B.2.5 `project_members` — which member is in which project (Prisma model `ProjectMember`)

| Column | PostgreSQL type | Prisma field | Null | Default | Key / constraint | Meaning |
|---|---|---|---|---|---|---|
| `project_id` | `INTEGER` | `projectId Int` | NO | — | PK part 1; FK `fk_project_members_project` → `projects.project_id` | The project. |
| `member_id` | `INTEGER` | `memberId Int` | NO | — | PK part 2; FK `fk_project_members_member` → `members.member_id` | The member. |
| `project_role` | `TEXT` | `projectRole String` | NO | `'member'` | `ck_project_members_role_not_blank` | Free-text label for the member's part in the project. There is no list of allowed roles and no lead concept in v1. |
| `joined_at` | `TIMESTAMPTZ` | `joinedAt DateTime` | NO | `now()` | — | When the member joined the project. |

## B.3 Relationships

| Relationship | Parent → child | Cardinality | Foreign key | On delete |
|---|---|---|---|---|
| A member has skills | `members` → `member_skills` | one-to-many | `member_skills.member_id` | RESTRICT |
| A skill is held by members | `skills` → `member_skills` | one-to-many | `member_skills.skill_id` | RESTRICT |
| Members ↔ skills | via `member_skills` | many-to-many | — | — |
| A project has team rows | `projects` → `project_members` | one-to-many | `project_members.project_id` | RESTRICT |
| A member joins projects | `members` → `project_members` | one-to-many | `project_members.member_id` | RESTRICT |
| Members ↔ projects (team) | via `project_members` | many-to-many | — | — |
| A member creates projects | `members` → `projects` | one-to-many | `projects.created_by_member_id` | RESTRICT |

## B.4 Project status values

| Value | Meaning (suggested) |
|---|---|
| `planned` | Idea or plan agreed; work not started. Default for new projects. |
| `active` | Work in progress. |
| `paused` | Work stopped for now; may resume. |
| `completed` | Finished. |

The database accepts any of the four at any time. Allowed changes between them are a backend decision (decision D-03).

## B.5 Constraint catalogue

| Name | Table | Type | Rule |
|---|---|---|---|
| `pk_members`, `pk_skills`, `pk_projects` | each table | PRIMARY KEY | Single identity column. |
| `pk_member_skills` | `member_skills` | PRIMARY KEY | `(member_id, skill_id)` |
| `pk_project_members` | `project_members` | PRIMARY KEY | `(project_id, member_id)` |
| `uq_members_email` | `members` | UNIQUE | No two members share an email. |
| `uq_skills_skill_name` | `skills` | UNIQUE | No two skills share a name. |
| `ck_members_full_name_not_blank` | `members` | CHECK | `btrim(full_name) <> ''` |
| `ck_members_email_format` | `members` | CHECK | `email = lower(btrim(email)) AND email LIKE '%_@_%'` |
| `ck_skills_skill_name_not_blank` | `skills` | CHECK | `btrim(skill_name) <> ''` |
| `ck_projects_title_not_blank` | `projects` | CHECK | `btrim(title) <> ''` |
| `ck_projects_status` | `projects` | CHECK | `status IN ('planned','active','completed','paused')` |
| `ck_project_members_role_not_blank` | `project_members` | CHECK | `btrim(project_role) <> ''` |
| `fk_member_skills_member`, `fk_member_skills_skill`, `fk_projects_created_by`, `fk_project_members_project`, `fk_project_members_member` | link tables and `projects` | FOREIGN KEY | See section 3. All `RESTRICT`. |

## B.6 Indexes

Primary-key and unique constraints create their own indexes. The indexes below are additional.

| Index | Table (columns) | Required by backlog? | Query it supports |
|---|---|---|---|
| `ix_projects_status` | `projects (status)` | **Yes** (DB-03) | Status-filtered project list: `SELECT project_id, title, status, created_at FROM projects WHERE status = 'active' ORDER BY created_at DESC;` |
| `ix_member_skills_skill_id` | `member_skills (skill_id)` | No (proposed) | Find members by skill: `... FROM member_skills WHERE skill_id = $1`. The primary key already serves lookups by member. |
| `ix_project_members_member_id` | `project_members (member_id)` | No (proposed) | List a member's projects. The primary key already serves lookups by project. |
| `ix_projects_created_by_member_id` | `projects (created_by_member_id)` | No (proposed) | List projects created by a member, and make the `RESTRICT` check on member deletion fast. |

## B.7 View, function and trigger

| Object | Definition | Columns / behaviour |
|---|---|---|
| View `project_member_summary` | Left join of `projects` to `project_members`, grouped by project. Created `WITH (security_invoker = true)`. | `project_id`, `title`, `status`, `member_count` (`integer`; 0 for projects with no team rows). Example: `SELECT * FROM project_member_summary WHERE status = 'active';` |
| Function `set_projects_updated_at()` | Sets `NEW.updated_at := clock_timestamp()`. | Trigger function; has a fixed empty `search_path`. |
| Trigger `trg_projects_set_updated_at` | `BEFORE UPDATE` on `projects`, `FOR EACH ROW`. | Every update to a project row sets `updated_at` to the current clock time, overriding any client-supplied value. |

## B.8 Data rules for sample and test data

- All sample values are fictional. Use `@example.com` addresses. Never store real member data in the repository.
- Do not supply `*_id` values for tables with identity columns; look parents up by natural key (`email`, `skill_name`, `title`) when inserting link rows.
- Sample data must include members with several skills and projects with several members (backlog SQL-01).


# Appendix C — Decision log

This appendix preserves prior context; D-22 supersedes backend-specific integration decisions for the current project scope.

| Item | Value |
|---|---|
| Version | 1.0 (draft for team review) |
| Date | 2026-11-05 |
| Maintained by | Coordinator (per backlog); drafted by the Database Domain Lead |
| Statuses | **Accepted** = decided by the Database Domain Lead on 2026-11-05. **Proposed** = recommended in this document, not yet decided; needs approval at design review (DES-04). **To verify** = depends on a fact that must be checked on the real Supabase project or in a Prisma spike. |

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
**Status:** Accepted. **Context:** "Most stable version for our project." **Decision:** Use PostgreSQL 17. The project needs no feature newer than PostgreSQL 15, and the only 15-and-later feature used is `security_invoker` on the view. The Coordinator confirms scripts were verified on PostgreSQL 17 on 2026-12-06; earlier records document PostgreSQL 16.15 and a team-reported clean run on PostgreSQL 18.6. **Consequence:** PostgreSQL 17 is the accepted compatibility target.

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
**Status:** Accepted. **Decision:** Add `ix_member_skills_skill_id`, `ix_project_members_member_id`, `ix_projects_created_by_member_id`. **Reason:** Each covers the "other direction" of a composite key or foreign key that the primary key does not serve; the creator index also speeds up the `RESTRICT` check on member deletes. **Consequence:** The required backlog index is `ix_projects_status`; the three supporting indexes are included in the accepted v1 design.

### D-16 The summary view runs with the caller's permissions
**Status:** Accepted. **Decision:** `project_member_summary` is created `WITH (security_invoker = true)` and counts with `LEFT JOIN`, so projects with no team show 0. `member_count` is cast to `integer` so JavaScript receives a number, not a `BigInt`. **Consequence:** Requires PostgreSQL 15 or newer. Prisma accesses the view with `$queryRaw`.

### D-17 Enable Row Level Security on Supabase
**Status:** Accepted; **To verify** on the intended project. **Context:** Supabase exposes tables in the `public` schema through its Data API, which is reachable with the project's public key. **Decision:** `sql/06_supabase_hardening.sql` enables Row Level Security on all five tables with no policies, so `anon` and `authenticated` API roles cannot access rows. **Consequence:** After running it, check Supabase Security Advisor. Kept out of `00_schema.sql` so the core schema stays plain PostgreSQL.

### D-18 One shared Supabase database, connection string shared privately
**Status:** Accepted (shared database); alternative **Proposed**. **Decision:** The Database Domain Lead creates one Supabase project. The connection string is given to teammates privately (password manager or direct message), never in GitHub, issues or pull requests, and each developer puts it in their own `.env`. **Risk:** Backend testing can change or delete other people's rows. **Alternative:** each developer creates their own free Supabase project and runs the same scripts, which removes the collision risk at the cost of nine more setups. Decide before the backend starts writing tests.

### D-19 Use the Supabase Session pooler connection
**Status:** Accepted. **Decision:** `DATABASE_URL` is the Session pooler string (port 5432). **Reason:** It works over IPv4, which university networks often require, and supports prepared statements and Prisma's migration and introspection commands; Supabase's Prisma guide recommends a single session-pooler URL for server-based deployments. The direct connection needs IPv6 unless a paid add-on is bought; the transaction pooler (port 6543) is for serverless functions. **Consequence:** One variable, one URL.

### D-20 Naming conventions
**Status:** Accepted. **Decision:** Database: `snake_case`, plural tables, constraint prefixes `pk_ fk_ uq_ ck_`, index prefix `ix_`. Prisma: `PascalCase` singular models, `camelCase` fields, explicit `@map` / `@@map` and constraint names matching the database. **Consequence:** Full mapping table in the SRS, section 8.2.

### D-21 Scripts are not re-runnable and never drop data
**Status:** Accepted. **Decision:** `00_schema.sql` uses plain `CREATE` statements without `IF NOT EXISTS` and without `DROP`. Running it a second time fails with "already exists" and changes nothing. **Consequence:** A way to reset the shared test database (for example a dev-only reset script kept outside `00_schema.sql`) is still needed and is open item OI-2 in the SRS.

### D-22 Database-only project; backend integration is out of scope
**Status:** Accepted by the Coordinator on 2026-12-06. **Decision:** The project deliverables are the PostgreSQL schema, SQL scripts, checks, database documentation, and Supabase verification. No API, backend application, Prisma setup, or backend integration/handoff is required. Backend-specific material in the original SRS and requirements is historical reference only and is not part of current acceptance. This supersedes backend integration items in D-06 to D-08, D-10, D-11, and D-20 and closes backend-related open items OI-1 and OI-5. **Remaining database closeout:** review and merge the D-17 script, then verify it on the intended Supabase project.


# Appendix D — SQL specification

These are the tested specification texts the PostgreSQL Developer and SQL Developer implement as the official `sql/` files. File names follow the backlog run order.

## D.1 `00_schema.sql`

```sql
-- 00_schema.sql  |  Community Project & Skills Database v1.0
-- Target: PostgreSQL 15, 16 or 17 (Supabase-hosted PostgreSQL 17 recommended)
-- Creates the five core tables, constraints and indexes in parent-before-child order.
-- Contains no DROP statements. Running it twice fails safely ("already exists").

CREATE TABLE members (
    member_id  INTEGER     GENERATED ALWAYS AS IDENTITY,
    full_name  TEXT        NOT NULL,
    email      TEXT        NOT NULL,
    bio        TEXT        NOT NULL DEFAULT '',
    joined_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_members                     PRIMARY KEY (member_id),
    CONSTRAINT uq_members_email               UNIQUE (email),
    CONSTRAINT ck_members_full_name_not_blank CHECK (btrim(full_name) <> ''),
    CONSTRAINT ck_members_email_format        CHECK (email = lower(btrim(email)) AND email LIKE '%_@_%')
);

CREATE TABLE skills (
    skill_id    INTEGER GENERATED ALWAYS AS IDENTITY,
    skill_name  TEXT    NOT NULL,
    CONSTRAINT pk_skills                      PRIMARY KEY (skill_id),
    CONSTRAINT uq_skills_skill_name           UNIQUE (skill_name),
    CONSTRAINT ck_skills_skill_name_not_blank CHECK (btrim(skill_name) <> '')
);

CREATE TABLE projects (
    project_id            INTEGER     GENERATED ALWAYS AS IDENTITY,
    title                 TEXT        NOT NULL,
    description           TEXT        NOT NULL DEFAULT '',
    status                TEXT        NOT NULL DEFAULT 'planned',
    created_by_member_id  INTEGER     NOT NULL,
    created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_projects                  PRIMARY KEY (project_id),
    CONSTRAINT ck_projects_title_not_blank  CHECK (btrim(title) <> ''),
    CONSTRAINT ck_projects_status           CHECK (status IN ('planned', 'active', 'completed', 'paused')),
    CONSTRAINT fk_projects_created_by       FOREIGN KEY (created_by_member_id)
        REFERENCES members (member_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);

CREATE TABLE member_skills (
    member_id  INTEGER NOT NULL,
    skill_id   INTEGER NOT NULL,
    CONSTRAINT pk_member_skills        PRIMARY KEY (member_id, skill_id),
    CONSTRAINT fk_member_skills_member FOREIGN KEY (member_id)
        REFERENCES members (member_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_member_skills_skill  FOREIGN KEY (skill_id)
        REFERENCES skills (skill_id)   ON DELETE RESTRICT ON UPDATE RESTRICT
);

CREATE TABLE project_members (
    project_id    INTEGER     NOT NULL,
    member_id     INTEGER     NOT NULL,
    project_role  TEXT        NOT NULL DEFAULT 'member',
    joined_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_project_members              PRIMARY KEY (project_id, member_id),
    CONSTRAINT ck_project_members_role_not_blank CHECK (btrim(project_role) <> ''),
    CONSTRAINT fk_project_members_project      FOREIGN KEY (project_id)
        REFERENCES projects (project_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_project_members_member       FOREIGN KEY (member_id)
        REFERENCES members (member_id)   ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- Required index (backlog DB-03): supports "list projects with a given status".
CREATE INDEX ix_projects_status ON projects (status);

-- Supporting indexes for the reverse side of each composite key and for the creator FK.
CREATE INDEX ix_member_skills_skill_id          ON member_skills (skill_id);
CREATE INDEX ix_project_members_member_id       ON project_members (member_id);
CREATE INDEX ix_projects_created_by_member_id   ON projects (created_by_member_id);
```

## D.2 `03_views.sql`

```sql
-- 03_views.sql  |  Requires PostgreSQL 15+ (security_invoker)
CREATE VIEW project_member_summary
    WITH (security_invoker = true) AS
SELECT  p.project_id,
        p.title,
        p.status,
        COUNT(pm.member_id)::integer AS member_count
FROM    projects p
LEFT JOIN project_members pm ON pm.project_id = p.project_id
GROUP BY p.project_id, p.title, p.status;
```

## D.3 `04_triggers.sql`

```sql
-- 04_triggers.sql
CREATE FUNCTION set_projects_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    NEW.updated_at := clock_timestamp();
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_projects_set_updated_at
    BEFORE UPDATE ON projects
    FOR EACH ROW
    EXECUTE FUNCTION set_projects_updated_at();
```

## D.4 `06_supabase_hardening.sql` (accepted, decision D-17)

```sql
-- 06_supabase_hardening.sql | Enable RLS on the five public application tables.
-- Decision D-17 is accepted. Run only after 00_schema.sql on the intended Supabase project.
-- No policies are created: anon/authenticated API roles cannot access rows until policies exist.
-- The backend must connect with its privileged database role.
-- This script is safe to re-run; it does not drop data, grants, or policies.
BEGIN;
ALTER TABLE public.members         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.skills          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.member_skills   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.projects        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.project_members ENABLE ROW LEVEL SECURITY;
COMMIT;
```

Run order on a new database: `00` → `01` (sample data) → `02` (examples) → `03` → `04` → `05` (transactions) → `checks/01` (verification). Run `06` only on the intended Supabase project after the core schema is reviewed; it enables RLS without creating policies. Files `01`, `02` and `05` belong to the SQL Developer; examples of the transaction are in section 6.4.

# Appendix E — Retired backend notes (D-22)

Prisma and application examples from the original draft have been removed from the active specification. Backend development is not a project deliverable.

# Appendix F — Verification results

Expected results for CHK-01 on a seeded database created from the Appendix D files. The team reported a clean PostgreSQL 18.6 run on 2026-12-05: all 21 rejection cases passed, including the four `ON DELETE RESTRICT` cases reporting `23001`; the behavior checks also passed. The Coordinator confirms the scripts were verified on PostgreSQL 17 on 2026-12-06. RLS behavior on the intended Supabase project remains to be verified.

| # | Case | Expected result | Observed SQLSTATE |
|---|---|---|---|
| 1 | Insert member with an existing email | rejected | `23505` |
| 2 | Insert member with upper-case email | rejected | `23514` |
| 3 | Insert member with email lacking `@` | rejected | `23514` |
| 4 | Insert member with blank full name | rejected | `23514` |
| 5 | Insert member with null full name | rejected | `23502` |
| 6 | Insert duplicate skill name | rejected | `23505` |
| 7 | Insert blank skill name | rejected | `23514` |
| 8 | Insert project with status `archived` | rejected | `23514` |
| 9 | Insert project with a creator that does not exist | rejected | `23503` |
| 10 | Insert project with null creator | rejected | `23502` |
| 11 | Insert duplicate member–skill pair | rejected | `23505` |
| 12 | Insert member–skill with a skill that does not exist | rejected | `23503` |
| 13 | Insert duplicate project–member pair | rejected | `23505` |
| 14 | Insert project–member with a project that does not exist | rejected | `23503` |
| 15 | Insert project–member with blank role | rejected | `23514` |
| 16 | Delete a member who has skills or team rows | rejected (RESTRICT) | `23001` |
| 17 | Delete a member who created projects | rejected (RESTRICT) | `23001` |
| 18 | Delete a skill that members hold | rejected (RESTRICT) | `23001` |
| 19 | Delete a project that has team rows | rejected (RESTRICT) | `23001` |
| 20 | Insert a row with an explicit `member_id` | rejected (identity is `ALWAYS`) | `428C9` |
| 21 | Update an existing `member_id` | rejected | `428C9` |

Behaviour checks:

| Check | Result |
|---|---|
| New project defaults | `status = 'planned'`, `description = ''` |
| `project_member_summary` on sample rows | Project with 2 team rows → `member_count = 2`; project with none → `0` |
| Update `projects.status` | `updated_at` moved forward |
| Client sets `updated_at = '2000-01-01'` | Overwritten by the trigger |
| Commit example | New project appears with `member_count = 1` |
| Rollback example | 0 rows named `Ghost Project` remain |
| Re-running `00_schema.sql` on the same database | Fails with "already exists"; nothing changed |
| `EXPLAIN` of the status query | Bitmap Index Scan on `ix_projects_status` (few-row table and 50 000-row table) |
