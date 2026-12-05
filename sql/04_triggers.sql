-- 04_triggers.sql | Maintain project updated_at timestamps.
-- Requires sql/00_schema.sql. Safe to run once on a database without this trigger.

CREATE FUNCTION set_projects_updated_at()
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
    BEFORE UPDATE ON projects
    FOR EACH ROW
    EXECUTE FUNCTION set_projects_updated_at();

-- Demonstration: inspect updated_at, update a project, and inspect it again.
-- The trigger also overwrites an explicitly supplied updated_at value.
-- Replace the title if this sample project is not present in your database.
SELECT project_id, title, updated_at
FROM projects
WHERE title = 'Community Garden Planner';

UPDATE projects
SET updated_at = TIMESTAMPTZ '2000-01-01 00:00:00+00'
WHERE title = 'Community Garden Planner';

SELECT project_id, title, updated_at
FROM projects
WHERE title = 'Community Garden Planner';
