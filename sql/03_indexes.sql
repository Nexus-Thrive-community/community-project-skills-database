-- DB-03: Create database indexes
-- Community Project & Skills Database

-- 1. Index for filtering projects by status
CREATE INDEX ix_projects_status
ON projects (status);

-- 2. Supporting index for searching member skills by skill_id
CREATE INDEX ix_member_skills_skill_id
ON member_skills (skill_id);

-- 3. Supporting index for finding project members by member_id
CREATE INDEX ix_project_members_member_id
ON project_members (member_id);

-- 4. Supporting index for finding projects by their creator
CREATE INDEX ix_projects_created_by_member_id
ON projects (created_by_member_id);