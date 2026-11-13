-- 02_query_examples.sql | Read-only examples for the documented use cases.
-- Run after 01_sample_data.sql. These queries use only the documented schema.

-- (a) Which fictional members are in the community?
SELECT member_id, full_name, email, bio, joined_at
FROM members
ORDER BY full_name, member_id;

-- (b) Which members have a particular skill? Change the skill name as needed.
SELECT members.member_id, members.full_name, skills.skill_name
FROM members
JOIN member_skills ON member_skills.member_id = members.member_id
JOIN skills ON skills.skill_id = member_skills.skill_id
WHERE skills.skill_name = 'PostgreSQL'
ORDER BY members.full_name, members.member_id;

-- (c) Which members are on each project? Projects without a team still appear.
SELECT
    projects.project_id,
    projects.title,
    projects.status,
    members.member_id,
    members.full_name,
    project_members.project_role
FROM projects
LEFT JOIN project_members ON project_members.project_id = projects.project_id
LEFT JOIN members ON members.member_id = project_members.member_id
ORDER BY projects.title, members.full_name NULLS LAST;

-- (d) How many team members does each project have?
-- Aggregate the base tables so this example works before 03_views.sql creates the summary view.
SELECT
    projects.project_id,
    projects.title,
    projects.status,
    COUNT(project_members.member_id)::integer AS member_count
FROM projects
LEFT JOIN project_members ON project_members.project_id = projects.project_id
GROUP BY projects.project_id, projects.title, projects.status
ORDER BY projects.title, projects.project_id;

-- (e) Which projects are currently active? This demonstrates the documented status-filtered query.
SELECT project_id, title, status, created_at
FROM projects
WHERE status = 'active'
ORDER BY created_at DESC, project_id;
