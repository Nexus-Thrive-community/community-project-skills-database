# Contributing

## Before you start

- Read the task issue, relevant SRS section, data dictionary, and applicable decision-log entries.
- Confirm dependencies are met and decisions are approved before implementation.
- Use a personal Supabase sandbox for development. Never test unreviewed SQL on the shared database.

## Branches and pull requests

- Use one issue, one branch, and one pull request per focused change.
- Suggested branch format: `feature/<issue-number>-short-name` or `docs/<issue-number>-short-name`.
- Link the issue in the pull request and use `Closes #<number>` when appropriate.
- Do not push directly to `main`.
- At least one reviewer is required. The Coordinator also reviews schema and SQL run-order changes.
- The file owner addresses feedback in their own branch; reviewers report issues rather than editing another owner's files.

## SQL and documentation rules

- Keep table, column, constraint, and index names aligned with `docs/data-dictionary.md`.
- Treat the SQL schema as the source of truth. A schema change requires an issue and a corresponding entry in `decisions.md` in the same pull request.
- Keep `sql/00_schema.sql` free of `DROP` and `IF NOT EXISTS` statements.
- Use fictional data only. Do not commit credentials, connection strings, real names, or real email addresses.
- State the affected run order and test procedure in each SQL pull request.

## Pull request checklist

- [ ] Linked issue and stated owner
- [ ] Scope and affected files are clear
- [ ] Names match the data dictionary, or approved changes are recorded
- [ ] Tested from an empty personal sandbox where applicable
- [ ] Run order and documentation updated where needed
- [ ] No secrets or real personal data included
- [ ] Reviewer approval received

