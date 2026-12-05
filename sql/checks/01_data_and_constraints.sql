-- CHK-01 | Verify the documented constraint failures and core behavior.
-- Prerequisites: run sql/00_schema.sql through sql/05_transactions.sql in order.
-- Run against a disposable, seeded database with psql:
--   psql -X -v ON_ERROR_STOP=1 -d community_project_test -f sql/checks/01_data_and_constraints.sql
-- The rejection cases catch each expected error inside a subtransaction. The
-- behavior checks run inside an outer transaction that is rolled back at end.

DO $chk01_rejections$
DECLARE
    test_case RECORD;
    observed_sqlstate TEXT;
    failures INTEGER := 0;
BEGIN
    FOR test_case IN
        SELECT * FROM (VALUES
            ('01 duplicate member email',
             $sql$INSERT INTO members (full_name, email) VALUES ('Duplicate Email', 'amina.yusuf@example.com')$sql$,
             '23505'),
            ('02 upper-case member email',
             $sql$INSERT INTO members (full_name, email) VALUES ('Upper Email', 'UPPER@example.com')$sql$,
             '23514'),
            ('03 malformed member email',
             $sql$INSERT INTO members (full_name, email) VALUES ('Bad Email', 'not-an-email')$sql$,
             '23514'),
            ('04 blank member name',
             $sql$INSERT INTO members (full_name, email) VALUES ('   ', 'blank-name@example.com')$sql$,
             '23514'),
            ('05 null member name',
             $sql$INSERT INTO members (full_name, email) VALUES (NULL, 'null-name@example.com')$sql$,
             '23502'),
            ('06 duplicate skill name',
             $sql$INSERT INTO skills (skill_name) VALUES ('PostgreSQL')$sql$,
             '23505'),
            ('07 blank skill name',
             $sql$INSERT INTO skills (skill_name) VALUES ('   ')$sql$,
             '23514'),
            ('08 unsupported project status',
             $sql$INSERT INTO projects (title, status, created_by_member_id) SELECT 'Bad Status', 'archived', member_id FROM members WHERE email = 'amina.yusuf@example.com'$sql$,
             '23514'),
            ('09 nonexistent project creator',
             $sql$INSERT INTO projects (title, created_by_member_id) VALUES ('Missing Creator', -999999)$sql$,
             '23503'),
            ('10 null project creator',
             $sql$INSERT INTO projects (title, created_by_member_id) VALUES ('Null Creator', NULL)$sql$,
             '23502'),
            ('11 duplicate member-skill pair',
             $sql$INSERT INTO member_skills (member_id, skill_id) SELECT member_id, skill_id FROM member_skills LIMIT 1$sql$,
             '23505'),
            ('12 nonexistent skill in member-skill pair',
             $sql$INSERT INTO member_skills (member_id, skill_id) SELECT member_id, -999999 FROM members WHERE email = 'amina.yusuf@example.com'$sql$,
             '23503'),
            ('13 duplicate project-member pair',
             $sql$INSERT INTO project_members (project_id, member_id) SELECT project_id, member_id FROM project_members LIMIT 1$sql$,
             '23505'),
            ('14 nonexistent project in team link',
             $sql$INSERT INTO project_members (project_id, member_id) SELECT -999999, member_id FROM members WHERE email = 'amina.yusuf@example.com'$sql$,
             '23503'),
            ('15 blank project role',
             $sql$INSERT INTO project_members (project_id, member_id, project_role) SELECT project_id, member_id, '   ' FROM project_members LIMIT 1$sql$,
             '23514'),
            ('16 delete member with linked rows',
             $sql$DELETE FROM members WHERE email = 'amina.yusuf@example.com'$sql$,
             '23503'),
            ('17 delete member who created a project',
             $sql$DELETE FROM members WHERE email = 'mateo.silva@example.com'$sql$,
             '23503'),
            ('18 delete skill held by a member',
             $sql$DELETE FROM skills WHERE skill_name = 'PostgreSQL'$sql$,
             '23503'),
            ('19 delete project with team rows',
             $sql$DELETE FROM projects WHERE title = 'Community Garden Planner'$sql$,
             '23503'),
            ('20 explicitly supply ALWAYS identity',
             $sql$INSERT INTO members (member_id, full_name, email) VALUES (2147483000, 'Explicit ID', 'explicit-id@example.com')$sql$,
             '428C9'),
            ('21 update ALWAYS identity',
             $sql$UPDATE members SET member_id = member_id + 1000 WHERE email = 'amina.yusuf@example.com'$sql$,
             '428C9')
        ) AS cases(case_name, statement, expected_sqlstate)
    LOOP
        observed_sqlstate := '00000';
        BEGIN
            EXECUTE test_case.statement;
        EXCEPTION WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS observed_sqlstate = RETURNED_SQLSTATE;
        END;

        RAISE NOTICE '% | expected % | observed %',
            test_case.case_name, test_case.expected_sqlstate, observed_sqlstate;

        IF observed_sqlstate <> test_case.expected_sqlstate THEN
            failures := failures + 1;
        END IF;
    END LOOP;

    IF failures > 0 THEN
        RAISE EXCEPTION 'CHK-01 rejection cases failed: % of 21', failures;
    END IF;
    RAISE NOTICE 'CHK-01 rejection cases passed: 21 of 21';
END;
$chk01_rejections$;

-- Behavior checks use temporary changes and roll them back at the end.
BEGIN;
DO $chk01_behavior$
DECLARE
    test_member_id INTEGER;
    test_project_id INTEGER;
    actual_status TEXT;
    actual_description TEXT;
    actual_member_count INTEGER;
    actual_updated_at TIMESTAMPTZ;
BEGIN
    SELECT member_id INTO STRICT test_member_id
    FROM members WHERE email = 'amina.yusuf@example.com';

    INSERT INTO projects (title, created_by_member_id)
    VALUES ('CHK-01 defaults and trigger', test_member_id)
    RETURNING project_id, status, description
    INTO test_project_id, actual_status, actual_description;

    IF actual_status <> 'planned' OR actual_description <> '' THEN
        RAISE EXCEPTION 'Project defaults check failed: status %, description %', actual_status, actual_description;
    END IF;
    RAISE NOTICE 'Behavior: project defaults passed';

    UPDATE projects
    SET updated_at = TIMESTAMPTZ '2000-01-01 00:00:00+00'
    WHERE project_id = test_project_id
    RETURNING updated_at INTO actual_updated_at;

    IF actual_updated_at <= TIMESTAMPTZ '2000-01-01 00:00:00+00' THEN
        RAISE EXCEPTION 'Trigger did not overwrite the supplied updated_at value';
    END IF;
    RAISE NOTICE 'Behavior: trigger overwrote client timestamp';

    INSERT INTO project_members (project_id, member_id)
    VALUES (test_project_id, test_member_id);
    INSERT INTO project_members (project_id, member_id)
    SELECT test_project_id, member_id
    FROM members WHERE email = 'noah.williams@example.com';
    SELECT member_count INTO actual_member_count
    FROM project_member_summary WHERE project_id = test_project_id;
    IF actual_member_count <> 2 THEN
        RAISE EXCEPTION 'View count check failed: expected 2, observed %', actual_member_count;
    END IF;
    RAISE NOTICE 'Behavior: summary view reports 2 team members';

    SELECT member_count INTO actual_member_count
    FROM project_member_summary WHERE title = 'Community Resource Map';
    IF actual_member_count <> 0 THEN
        RAISE EXCEPTION 'Empty-team view check failed: expected 0, observed %', actual_member_count;
    END IF;
    RAISE NOTICE 'Behavior: empty-team project reports 0';

    -- The exception block is a subtransaction: the project and team insert
    -- inside it are undone when the expected foreign-key violation occurs.
    BEGIN
        INSERT INTO projects (title, created_by_member_id)
        VALUES ('Ghost Project', test_member_id);
        INSERT INTO project_members (project_id, member_id)
        VALUES (currval(pg_get_serial_sequence('projects', 'project_id')), -999999);
    EXCEPTION WHEN foreign_key_violation THEN
        NULL;
    END;

    IF EXISTS (SELECT 1 FROM projects WHERE title = 'Ghost Project') THEN
        RAISE EXCEPTION 'Rollback behavior check failed: Ghost Project remains';
    END IF;
    RAISE NOTICE 'Behavior: failed team insert leaves no Ghost Project';
END;
$chk01_behavior$;
ROLLBACK;

