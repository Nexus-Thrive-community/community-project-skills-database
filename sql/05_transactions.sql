-- 05_transactions.sql | Demonstrate an atomic project/team write and rollback.
-- Requires sql/00_schema.sql and sample member amina.yusuf@example.com.
-- Run with psql. The expected FK failure below temporarily disables
-- ON_ERROR_STOP so the script can issue ROLLBACK and report the final count.

-- Commit path: the project and its creator's first team row are committed together.
BEGIN;
WITH new_project AS (
    INSERT INTO projects (title, description, status, created_by_member_id)
    VALUES (
        'Intro to SQL Workshop',
        'Fictional transaction demonstration',
        'planned',
        (SELECT member_id FROM members WHERE email = 'amina.yusuf@example.com')
    )
    RETURNING project_id, created_by_member_id
)
INSERT INTO project_members (project_id, member_id)
SELECT project_id, created_by_member_id
FROM new_project;
COMMIT;

-- Rollback path: the team insert references a nonexistent member and fails.
-- PostgreSQL marks the transaction aborted after that error. Issue ROLLBACK
-- to discard the project insert as well. psql's stop-on-error is disabled only
-- for this expected failure, then restored immediately after the rollback.
\set ON_ERROR_STOP off
BEGIN;
INSERT INTO projects (title, created_by_member_id)
VALUES (
    'Ghost Project',
    (SELECT member_id FROM members WHERE email = 'amina.yusuf@example.com')
);
INSERT INTO project_members (project_id, member_id)
VALUES (
    currval(pg_get_serial_sequence('projects', 'project_id')),
    999999
);
-- The expected FK error occurs above; rollback discards the project row.
ROLLBACK;
\set ON_ERROR_STOP on

SELECT count(*) AS ghost_project_rows
FROM projects
WHERE title = 'Ghost Project';
