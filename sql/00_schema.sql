/*
=========================================================
 Project: Community Project & Skills Database
 File: 00_schema.sql
 Purpose: Create the five main database tables
 Database: PostgreSQL
=========================================================
*/


-- ==========================================
-- 1. MEMBERS TABLE
-- ==========================================

CREATE TABLE members (
    member_id  INTEGER GENERATED ALWAYS AS IDENTITY,
    full_name  TEXT        NOT NULL,
    email      TEXT        NOT NULL,
    bio        TEXT        NOT NULL DEFAULT '',
    joined_at  TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT pk_members
        PRIMARY KEY (member_id),

    CONSTRAINT uq_members_email
        UNIQUE (email),

    CONSTRAINT ck_members_full_name_not_blank
        CHECK (btrim(full_name) <> ''),

    CONSTRAINT ck_members_email_format
        CHECK (email = lower(btrim(email)) AND email LIKE '%_@_%')
);


-- ==========================================
-- 2. SKILLS TABLE
-- ==========================================

CREATE TABLE skills (
    skill_id    INTEGER GENERATED ALWAYS AS IDENTITY,
    skill_name  TEXT    NOT NULL,

    CONSTRAINT pk_skills
        PRIMARY KEY (skill_id),

    CONSTRAINT uq_skills_skill_name
        UNIQUE (skill_name),

    CONSTRAINT ck_skills_skill_name_not_blank
        CHECK (btrim(skill_name) <> '')
);


-- ==========================================
-- 3. PROJECTS TABLE
-- ==========================================

CREATE TABLE projects (
    project_id            INTEGER     GENERATED ALWAYS AS IDENTITY,
    title                 TEXT        NOT NULL,
    description           TEXT        NOT NULL DEFAULT '',
    status                TEXT        NOT NULL DEFAULT 'planned',
    created_by_member_id  INTEGER     NOT NULL,
    created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT pk_projects
        PRIMARY KEY (project_id),

    CONSTRAINT ck_projects_title_not_blank
        CHECK (btrim(title) <> ''),

    CONSTRAINT ck_projects_status
        CHECK (status IN ('planned', 'active', 'completed', 'paused')),

    CONSTRAINT fk_projects_created_by
        FOREIGN KEY (created_by_member_id)
        REFERENCES members (member_id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT
);


-- ==========================================
-- 4. MEMBER_SKILLS TABLE
-- ==========================================

CREATE TABLE member_skills (
    member_id  INTEGER NOT NULL,
    skill_id   INTEGER NOT NULL,

    CONSTRAINT pk_member_skills
        PRIMARY KEY (member_id, skill_id),

    CONSTRAINT fk_member_skills_member
        FOREIGN KEY (member_id)
        REFERENCES members (member_id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT,

    CONSTRAINT fk_member_skills_skill
        FOREIGN KEY (skill_id)
        REFERENCES skills (skill_id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT
);


-- ==========================================
-- 5. PROJECT_MEMBERS TABLE
-- ==========================================

CREATE TABLE project_members (
    project_id    INTEGER     NOT NULL,
    member_id     INTEGER     NOT NULL,
    project_role  TEXT        NOT NULL DEFAULT 'member',
    joined_at     TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT pk_project_members
        PRIMARY KEY (project_id, member_id),

    CONSTRAINT ck_project_members_role_not_blank
        CHECK (btrim(project_role) <> ''),

    CONSTRAINT fk_project_members_project
        FOREIGN KEY (project_id)
        REFERENCES projects (project_id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT,

    CONSTRAINT fk_project_members_member
        FOREIGN KEY (member_id)
        REFERENCES members (member_id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT
);







-- DB-03: Database indexes
-- These indexes support frequently used searches.

-- Index for filtering projects by status.
-- Example query supported by this index:
-- SELECT project_id, title, status
-- FROM projects
-- WHERE status = 'active';

CREATE INDEX ix_projects_status
ON projects (status);

-- index for searching member skills.
CREATE INDEX ix_member_skills_skill_id
ON member_skills (skill_id);

--  index for finding project members.
CREATE INDEX ix_project_members_member_id
ON project_members (member_id);

--  index for finding projects by creator.
CREATE INDEX ix_projects_created_by_member_id
ON projects (created_by_member_id);