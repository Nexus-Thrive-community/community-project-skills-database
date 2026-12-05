-- 03_views.sql | Summarize the number of team members in each project.
-- Requires PostgreSQL 15+ for security_invoker (approved decision D-16).

CREATE VIEW project_member_summary
    WITH (security_invoker = true) AS
SELECT
    projects.project_id,
    projects.title,
    projects.status,
    COUNT(project_members.member_id)::integer AS member_count
FROM projects
LEFT JOIN project_members
    ON project_members.project_id = projects.project_id
GROUP BY projects.project_id, projects.title, projects.status;

-- Demonstration: every project appears, including projects with no team (count 0).
SELECT project_id, title, status, member_count
FROM project_member_summary
ORDER BY project_id;
