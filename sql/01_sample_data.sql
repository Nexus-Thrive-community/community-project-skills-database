-- 01_sample_data.sql | Fictional seed data for the Community Project & Skills Database.
-- Run once, after 00_schema.sql, against an empty database. Re-running will hit unique constraints.
-- All member emails are fictional and use the reserved example.com domain.

BEGIN;

-- Members
INSERT INTO members (full_name, email, bio)
VALUES
    ('Amina Yusuf', 'amina.yusuf@example.com', 'Community organizer interested in open data.'),
    ('Daniel Okafor', 'daniel.okafor@example.com', 'Builds practical tools for local groups.'),
    ('Lina Chen', 'lina.chen@example.com', 'Designer focused on accessible digital services.'),
    ('Mateo Silva', 'mateo.silva@example.com', 'Enjoys mapping neighborhood resources.'),
    ('Priya Nair', 'priya.nair@example.com', 'Helps teams plan workshops and learning events.'),
    ('Noah Williams', 'noah.williams@example.com', 'Works with community data and visualization.'),
    ('Sofia Petrov', 'sofia.petrov@example.com', 'Documents local stories and shared history.'),
    ('Ethan Brooks', 'ethan.brooks@example.com', 'Writes guides and supports community training.');

-- Skills
INSERT INTO skills (skill_name)
VALUES
    ('PostgreSQL'),
    ('JavaScript'),
    ('Python'),
    ('Data Visualization'),
    ('UX Design'),
    ('Project Management'),
    ('Technical Writing'),
    ('GIS Mapping');

-- Projects. Match each creator by the unique member email, not by a generated ID.
INSERT INTO projects (title, description, status, created_by_member_id)
SELECT
    seed.title,
    seed.description,
    seed.status,
    members.member_id
FROM (
    VALUES
        ('Community Garden Planner', 'Plan shared garden spaces and volunteer schedules.', 'active', 'amina.yusuf@example.com'),
        ('Open Data Dashboard', 'Present useful local statistics in an accessible dashboard.', 'planned', 'daniel.okafor@example.com'),
        ('Digital Skills Workshop', 'Run practical sessions on everyday digital tools.', 'paused', 'priya.nair@example.com'),
        ('Neighborhood Oral History', 'Collect and organize fictional community history interviews.', 'completed', 'sofia.petrov@example.com'),
        ('Community Resource Map', 'Map local services and community resources.', 'active', 'mateo.silva@example.com')
) AS seed(title, description, status, creator_email)
JOIN members ON members.email = seed.creator_email;

-- Member-skill relationships. Resolve both IDs by their unique natural keys.
WITH sample_member_skills (member_email, skill_name) AS (
    VALUES
        ('amina.yusuf@example.com', 'Project Management'),
        ('amina.yusuf@example.com', 'PostgreSQL'),
        ('amina.yusuf@example.com', 'Technical Writing'),
        ('daniel.okafor@example.com', 'JavaScript'),
        ('daniel.okafor@example.com', 'PostgreSQL'),
        ('daniel.okafor@example.com', 'Python'),
        ('lina.chen@example.com', 'UX Design'),
        ('lina.chen@example.com', 'Technical Writing'),
        ('mateo.silva@example.com', 'GIS Mapping'),
        ('mateo.silva@example.com', 'Python'),
        ('priya.nair@example.com', 'Project Management'),
        ('priya.nair@example.com', 'Technical Writing'),
        ('noah.williams@example.com', 'Data Visualization'),
        ('noah.williams@example.com', 'Python'),
        ('noah.williams@example.com', 'PostgreSQL'),
        ('sofia.petrov@example.com', 'Technical Writing'),
        ('sofia.petrov@example.com', 'UX Design'),
        ('ethan.brooks@example.com', 'JavaScript'),
        ('ethan.brooks@example.com', 'Technical Writing'),
        ('ethan.brooks@example.com', 'Project Management')
)
INSERT INTO member_skills (member_id, skill_id)
SELECT members.member_id, skills.skill_id
FROM sample_member_skills AS sample
JOIN members ON members.email = sample.member_email
JOIN skills ON skills.skill_name = sample.skill_name;

-- Project teams. The project title and creator email identify each sample project.
-- Community Resource Map intentionally has no project_members row.
WITH sample_project_members (project_title, creator_email, member_email, project_role) AS (
    VALUES
        ('Community Garden Planner', 'amina.yusuf@example.com', 'amina.yusuf@example.com', 'coordinator'),
        ('Community Garden Planner', 'amina.yusuf@example.com', 'lina.chen@example.com', 'designer'),
        ('Community Garden Planner', 'amina.yusuf@example.com', 'mateo.silva@example.com', 'mapper'),
        ('Open Data Dashboard', 'daniel.okafor@example.com', 'daniel.okafor@example.com', 'developer'),
        ('Open Data Dashboard', 'daniel.okafor@example.com', 'priya.nair@example.com', 'data curator'),
        ('Open Data Dashboard', 'daniel.okafor@example.com', 'noah.williams@example.com', 'analyst'),
        ('Digital Skills Workshop', 'priya.nair@example.com', 'priya.nair@example.com', 'facilitator'),
        ('Digital Skills Workshop', 'priya.nair@example.com', 'ethan.brooks@example.com', 'writer'),
        ('Neighborhood Oral History', 'sofia.petrov@example.com', 'sofia.petrov@example.com', 'coordinator'),
        ('Neighborhood Oral History', 'sofia.petrov@example.com', 'lina.chen@example.com', 'interviewer'),
        ('Neighborhood Oral History', 'sofia.petrov@example.com', 'ethan.brooks@example.com', 'editor'),
        ('Neighborhood Oral History', 'sofia.petrov@example.com', 'noah.williams@example.com', 'archivist')
)
INSERT INTO project_members (project_id, member_id, project_role)
SELECT projects.project_id, team_member.member_id, sample.project_role
FROM sample_project_members AS sample
JOIN members AS creator ON creator.email = sample.creator_email
JOIN projects
    ON projects.title = sample.project_title
   AND projects.created_by_member_id = creator.member_id
JOIN members AS team_member ON team_member.email = sample.member_email;

COMMIT;
