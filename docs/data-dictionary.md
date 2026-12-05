# Data Dictionary — Community Project & Skills Database v1.0

| Item | Value |
|---|---|
| Version | 1.0 (database-only implementation baseline) |
| Date | 2026-11-05 |
| Last updated | 2026-12-06 |
| Owner | Database Domain Lead (Database Designer role) |
| Source of truth | This file, the ER diagram, and `sql/00_schema.sql` must always agree (backlog DES-03, DB-04) |
| Target engine | PostgreSQL 17; the Coordinator confirms script verification on PostgreSQL 17 (2026-12-06) |

![ER diagram](diagrams/erd.png)

Prisma model names and fields in this original dictionary are historical mapping notes only (D-22). The active contract is the PostgreSQL schema and SQL scripts.

Diagram source: `diagrams/erd.mmd` (Mermaid; also importable into draw.io).

## 1. Conventions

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

## 2. Tables

### 2.1 `members` — one row per community member (Prisma model `Member`)

| Column | PostgreSQL type | Prisma field | Null | Default | Key / constraint | Meaning |
|---|---|---|---|---|---|---|
| `member_id` | `INTEGER` identity | `memberId Int` | NO | generated | PK `pk_members` | Stable identifier of the member. |
| `full_name` | `TEXT` | `fullName String` | NO | — | `ck_members_full_name_not_blank` | Member's display name. Must contain a non-space character. |
| `email` | `TEXT` | `email String` | NO | — | UNIQUE `uq_members_email`; `ck_members_email_format` | Contact email. Must be lower-case, trimmed, and contain `@` with text on both sides. |
| `bio` | `TEXT` | `bio String` | NO | `''` | — | Short free-text biography. May be blank. |
| `joined_at` | `TIMESTAMPTZ` | `joinedAt DateTime` | NO | `now()` | — | When the member record was created. |

### 2.2 `skills` — one row per distinct skill (Prisma model `Skill`)

| Column | PostgreSQL type | Prisma field | Null | Default | Key / constraint | Meaning |
|---|---|---|---|---|---|---|
| `skill_id` | `INTEGER` identity | `skillId Int` | NO | generated | PK `pk_skills` | Stable identifier of the skill. |
| `skill_name` | `TEXT` | `skillName String` | NO | — | UNIQUE `uq_skills_skill_name`; `ck_skills_skill_name_not_blank` | Name of the skill (for example `PostgreSQL`). Uniqueness is case-sensitive; callers needing case-insensitive matching should normalize input. |

### 2.3 `member_skills` — which member has which skill (Prisma model `MemberSkill`)

| Column | PostgreSQL type | Prisma field | Null | Default | Key / constraint | Meaning |
|---|---|---|---|---|---|---|
| `member_id` | `INTEGER` | `memberId Int` | NO | — | PK part 1; FK `fk_member_skills_member` → `members.member_id` | The member. |
| `skill_id` | `INTEGER` | `skillId Int` | NO | — | PK part 2; FK `fk_member_skills_skill` → `skills.skill_id` | The skill. |

The pair is the primary key, so the same skill cannot be attached to the same member twice. Version 1 stores no proficiency level (backlog §04). Changing a link means removing it and adding a new one.

### 2.4 `projects` — one row per project (Prisma model `Project`)

| Column | PostgreSQL type | Prisma field | Null | Default | Key / constraint | Meaning |
|---|---|---|---|---|---|---|
| `project_id` | `INTEGER` identity | `projectId Int` | NO | generated | PK `pk_projects` | Stable identifier of the project. |
| `title` | `TEXT` | `title String` | NO | — | `ck_projects_title_not_blank` | Project title. |
| `description` | `TEXT` | `description String` | NO | `''` | — | Free-text description. May be blank. |
| `status` | `TEXT` | `status String` | NO | `'planned'` | `ck_projects_status` | One of `planned`, `active`, `completed`, `paused` (section 4). |
| `created_by_member_id` | `INTEGER` | `createdByMemberId Int` | NO | — | FK `fk_projects_created_by` → `members.member_id` | The member who created the record. It is a record of authorship only; it grants no rights (no roles in v1). |
| `created_at` | `TIMESTAMPTZ` | `createdAt DateTime` | NO | `now()` | — | When the project record was created. |
| `updated_at` | `TIMESTAMPTZ` | `updatedAt DateTime` | NO | `now()` | maintained by trigger `trg_projects_set_updated_at` | Time of the last change to the row. Always set by the database; any value a client sends is overwritten. |

### 2.5 `project_members` — which member is in which project (Prisma model `ProjectMember`)

| Column | PostgreSQL type | Prisma field | Null | Default | Key / constraint | Meaning |
|---|---|---|---|---|---|---|
| `project_id` | `INTEGER` | `projectId Int` | NO | — | PK part 1; FK `fk_project_members_project` → `projects.project_id` | The project. |
| `member_id` | `INTEGER` | `memberId Int` | NO | — | PK part 2; FK `fk_project_members_member` → `members.member_id` | The member. |
| `project_role` | `TEXT` | `projectRole String` | NO | `'member'` | `ck_project_members_role_not_blank` | Free-text label for the member's part in the project. There is no list of allowed roles and no lead concept in v1. |
| `joined_at` | `TIMESTAMPTZ` | `joinedAt DateTime` | NO | `now()` | — | When the member joined the project. |

## 3. Relationships

| Relationship | Parent → child | Cardinality | Foreign key | On delete |
|---|---|---|---|---|
| A member has skills | `members` → `member_skills` | one-to-many | `member_skills.member_id` | RESTRICT |
| A skill is held by members | `skills` → `member_skills` | one-to-many | `member_skills.skill_id` | RESTRICT |
| Members ↔ skills | via `member_skills` | many-to-many | — | — |
| A project has team rows | `projects` → `project_members` | one-to-many | `project_members.project_id` | RESTRICT |
| A member joins projects | `members` → `project_members` | one-to-many | `project_members.member_id` | RESTRICT |
| Members ↔ projects (team) | via `project_members` | many-to-many | — | — |
| A member creates projects | `members` → `projects` | one-to-many | `projects.created_by_member_id` | RESTRICT |

## 4. Project status values

| Value | Meaning (suggested) |
|---|---|
| `planned` | Idea or plan agreed; work not started. Default for new projects. |
| `active` | Work in progress. |
| `paused` | Work stopped for now; may resume. |
| `completed` | Finished. |

The database accepts any of the four at any time. Transition rules are outside the database scope (decision D-03).

## 5. Constraint catalogue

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

## 6. Indexes

Primary-key and unique constraints create their own indexes. The indexes below are additional.

| Index | Table (columns) | Required by backlog? | Query it supports |
|---|---|---|---|
| `ix_projects_status` | `projects (status)` | **Yes** (DB-03) | Status-filtered project list: `SELECT project_id, title, status, created_at FROM projects WHERE status = 'active' ORDER BY created_at DESC;` |
| `ix_member_skills_skill_id` | `member_skills (skill_id)` | No (accepted under D-15) | Find members by skill: `... FROM member_skills WHERE skill_id = $1`. The primary key already serves lookups by member. |
| `ix_project_members_member_id` | `project_members (member_id)` | No (accepted under D-15) | List a member's projects. The primary key already serves lookups by project. |
| `ix_projects_created_by_member_id` | `projects (created_by_member_id)` | No (accepted under D-15) | List projects created by a member, and make the `RESTRICT` check on member deletion fast. |

## 7. View, function and trigger

| Object | Definition | Columns / behaviour |
|---|---|---|
| View `project_member_summary` | Left join of `projects` to `project_members`, grouped by project. Created `WITH (security_invoker = true)`. | `project_id`, `title`, `status`, `member_count` (`integer`; 0 for projects with no team rows). Example: `SELECT * FROM project_member_summary WHERE status = 'active';` |
| Function `set_projects_updated_at()` | Sets `NEW.updated_at := clock_timestamp()`. | Trigger function; has a fixed empty `search_path`. |
| Trigger `trg_projects_set_updated_at` | `BEFORE UPDATE` on `projects`, `FOR EACH ROW`. | Every update to a project row sets `updated_at` to the current clock time, overriding any client-supplied value. |

## 8. Data rules for sample and test data

- All sample values are fictional. Use `@example.com` addresses. Never store real member data in the repository.
- Do not supply `*_id` values for tables with identity columns; look parents up by natural key (`email`, `skill_name`, `title`) when inserting link rows.
- Sample data must include members with several skills and projects with several members (backlog SQL-01).
