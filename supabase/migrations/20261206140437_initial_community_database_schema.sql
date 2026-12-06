-- Initial Community Project & Skills Database schema
-- PostgreSQL 17; database-only scope. No sample data or RLS policies.

CREATE TABLE public.members (
    member_id INTEGER GENERATED ALWAYS AS IDENTITY,
    full_name TEXT NOT NULL,
    email TEXT NOT NULL,
    bio TEXT NOT NULL DEFAULT '',
    joined_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_members PRIMARY KEY (member_id),
    CONSTRAINT uq_members_email UNIQUE (email),
    CONSTRAINT ck_members_full_name_not_blank CHECK (btrim(full_name) <> ''),
    CONSTRAINT ck_members_email_format CHECK (email = lower(btrim(email)) AND email LIKE '%_@_%')
);

CREATE TABLE public.skills (
    skill_id INTEGER GENERATED ALWAYS AS IDENTITY,
    skill_name TEXT NOT NULL,
    CONSTRAINT pk_skills PRIMARY KEY (skill_id),
    CONSTRAINT uq_skills_skill_name UNIQUE (skill_name),
    CONSTRAINT ck_skills_skill_name_not_blank CHECK (btrim(skill_name) <> '')
);

CREATE TABLE public.projects (
    project_id INTEGER GENERATED ALWAYS AS IDENTITY,
    title TEXT NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    status TEXT NOT NULL DEFAULT 'planned',
    created_by_member_id INTEGER NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_projects PRIMARY KEY (project_id),
    CONSTRAINT ck_projects_title_not_blank CHECK (btrim(title) <> ''),
    CONSTRAINT ck_projects_status CHECK (status IN ('planned', 'active', 'completed', 'paused')),
    CONSTRAINT fk_projects_created_by FOREIGN KEY (created_by_member_id)
        REFERENCES public.members (member_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);

CREATE TABLE public.member_skills (
    member_id INTEGER NOT NULL,
    skill_id INTEGER NOT NULL,
    CONSTRAINT pk_member_skills PRIMARY KEY (member_id, skill_id),
    CONSTRAINT fk_member_skills_member FOREIGN KEY (member_id)
        REFERENCES public.members (member_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_member_skills_skill FOREIGN KEY (skill_id)
        REFERENCES public.skills (skill_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);

CREATE TABLE public.project_members (
    project_id INTEGER NOT NULL,
    member_id INTEGER NOT NULL,
    project_role TEXT NOT NULL DEFAULT 'member',
    joined_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_project_members PRIMARY KEY (project_id, member_id),
    CONSTRAINT ck_project_members_role_not_blank CHECK (btrim(project_role) <> ''),
    CONSTRAINT fk_project_members_project FOREIGN KEY (project_id)
        REFERENCES public.projects (project_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_project_members_member FOREIGN KEY (member_id)
        REFERENCES public.members (member_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);

CREATE INDEX ix_projects_status ON public.projects (status);
CREATE INDEX ix_member_skills_skill_id ON public.member_skills (skill_id);
CREATE INDEX ix_project_members_member_id ON public.project_members (member_id);
CREATE INDEX ix_projects_created_by_member_id ON public.projects (created_by_member_id);

CREATE VIEW public.project_member_summary
    WITH (security_invoker = true) AS
SELECT
    projects.project_id,
    projects.title,
    projects.status,
    COUNT(project_members.member_id)::integer AS member_count
FROM public.projects
LEFT JOIN public.project_members
    ON project_members.project_id = projects.project_id
GROUP BY projects.project_id, projects.title, projects.status;

CREATE FUNCTION public.set_projects_updated_at()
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
    BEFORE UPDATE ON public.projects
    FOR EACH ROW
    EXECUTE FUNCTION public.set_projects_updated_at();

ALTER TABLE public.members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.skills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.member_skills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.projects ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.project_members ENABLE ROW LEVEL SECURITY;
