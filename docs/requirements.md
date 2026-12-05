# Requirements — Community Project & Skills Database v1.0

> **Current scope (D-22):** Database-only. No backend application, API, Prisma integration, or backend handoff is required. Backend-specific requirements below are retained from the original draft as historical context and are not current acceptance criteria. The Coordinator confirms PostgreSQL 17 script verification on 2026-12-06; intended Supabase RLS verification remains open.

| Item | Value |
|---|---|
| Version | 1.0 (database-only implementation baseline) |
| Date | 2026-11-05 |
| Last updated | 2026-12-06 |
| Owner | Database Domain Lead (Database Designer role); decisions are tracked in `decisions.md` |
| Inputs | Database Backlog v1.0; Backend API PRD v1.0 (3 Nov 2026); decisions made by the Database Domain Lead on 2026-11-05 |

## 1. Purpose and scope

A learning-focused PostgreSQL database that stores community members, their skills, projects, and project teams. The deliverable is the database schema, SQL scripts, checks, and documentation.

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

## 2. Stakeholders

| Stakeholder | Interest |
|---|---|
| Database Domain Lead | Owns this document set and the schema. |
| Database Designer, PostgreSQL Developer, SQL Developer | Deliver design, schema, and SQL examples (backlog roles). |
| Coordinator (project and technical lead) | Approves the design, maintains GitHub, assembles the repository. |
| Backend Domain Lead and developers | Consume the database through Prisma; need a stable contract. |
| Other domains (Frontend, Data and AI, Cyber Security) | No direct dependency in version 1. |

## 3. Assumptions and constraints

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

## 4. Use cases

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

## 5. Database requirements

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

## 6. Non-functional requirements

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

## 7. What the backend can rely on

- The five tables and constraints exactly as in `data-dictionary.md`.
- Duplicate emails, skill names, member-skill pairs and project-member pairs are rejected by the database.
- Invalid status values, blank required text and badly formed emails are rejected by the database.
- A parent row cannot be deleted while child rows reference it.
- `updated_at` is always correct without the backend setting it.
- Identity IDs are assigned by the database and cannot be changed.

The backend is responsible for: input validation and normalisation (trim text, lower-case email, normalise skill-name casing), status transition rules, ordered cleanup before deletes, transaction boundaries, and mapping database errors to API errors. Details are in the SRS, sections 8 and 9.

## 8. Coverage of the backend PRD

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

## 9. Acceptance criteria

1. The scripts in `sql/` run in order on an empty database with no errors.
2. Every failure case in the SRS verification table (Appendix F) is rejected with the listed error code.
3. `project_member_summary` returns one row per project with the right counts on the sample data.
4. Updating a project row changes `updated_at`.
5. The ROLLBACK example leaves no partial rows.
6. ER diagram, data dictionary, SQL and Prisma schema use the same names (checked in review DB-04).
7. A backend developer can connect with a `.env` file and run the smoke test in the SRS without editing any other file.
