# ETHAN CBT — Neon backend

This directory documents the Neon migration for the existing ETHAN CBT application.

## Target infrastructure

- Neon project: `ETHAN CBT`
- Project ID: `solitary-heart-70247043`
- Branch: `production` (`br-rapid-hill-bg3vmr9b`)
- Database: `ethan_cbt`
- PostgreSQL: 17
- Authentication: Neon Auth (Better Auth), exposed to the existing frontend through Neon's Supabase-compatible adapter
- Database API: Neon Data API (PostgREST-compatible)

## Browser configuration

The public endpoints are set in `config.js`:

- Neon Auth URL: `https://ep-damp-scene-bg132nym.neonauth.c-9.eu-central-1.aws.neon.tech/ethan_cbt/auth`
- Neon Data API URL: `https://ep-damp-scene-bg132nym.apirest.c-9.eu-central-1.aws.neon.tech/ethan_cbt/rest/v1`

These are public service endpoints, not database credentials. Never put a Neon connection string, database password, or privileged key in browser code.

## Database foundation

The database has the following 17 institution-scoped application tables:

1. institutions
2. profiles
3. institution_members
4. subjects
5. question_banks
6. questions
7. question_options
8. question_answer_keys
9. exams
10. exam_questions
11. candidate_assignments
12. exam_sessions
13. exam_session_questions
14. candidate_answers
15. exam_results
16. exam_events
17. audit_logs

Neon Auth manages its own `neon_auth` schema. The public `profiles` table is created lazily for a signed-in user by the `get_my_memberships` RPC, which reads the matching identity from Neon Auth's own user table inside a security-definer helper.

## Database security

- RLS is enabled on all 17 public tables.
- No anonymous table grants are intentionally added.
- Candidate-facing question content is served from the server-side `get_exam_session` function using session snapshots; answer keys are not exposed to candidates.
- Candidate answers are saved through `save_candidate_answer`; direct candidate reads of answer rows are not allowed.
- Candidate results are returned only by `get_my_published_results` after release.
- Staff access is institution-scoped and role-checked.
- Security-definer RPCs use fixed search paths and explicit membership/session checks.

## Application RPCs

- `get_my_memberships`
- `create_question_with_key`
- `get_institution_members`
- `manage_institution_member`
- `release_exam_results`
- `mark_candidate_answer`
- `get_my_assigned_exams`
- `begin_exam`
- `get_exam_session`
- `save_candidate_answer`
- `submit_exam`
- `record_exam_event`
- `get_my_published_results`

## Authentication and first-owner bootstrap

The first owner must register through the CBT sign-up screen using the existing verified owner email already associated with the Ethan Digital Academy institution. On first membership lookup, the database grants the owner role only when there are no institution memberships and the email matches that pre-authorised owner identity. Do not remove this guard or replace it with an unrestricted first-user-is-owner rule.

New candidates and staff must first create their own Neon Auth account. An owner or administrator can then assign their institution role in the existing Candidates & Staff screen.

## Migration notes

The migration scripts are applied in order: `001-foundation.sql`, then `002-profile-from-neon-auth.sql`, then `003-owner-bootstrap-email.sql`. The live Supabase project was inactive and was not restored. No Supabase database backup was available in the repository, so historical users, candidate passwords, exam records and results have not been copied. Users will need to register again; previous examination history is not present in this clean Neon database.

The original Supabase migration archive was not committed to GitHub. The Neon foundation was reconstructed from the live application contract and recorded project documentation, verified against Neon table metadata, and captured in `001-foundation.sql` so the new database can be rebuilt. Keep future schema and RPC changes in numbered SQL migrations and test every workflow on the preview deployment.

## Cutover checklist

- [ ] Verify Neon Auth sign-up, sign-in, sign-out and password recovery in a browser.
- [ ] Verify the first-owner bootstrap with the authorised owner account.
- [ ] Verify candidate registration and staff member assignment.
- [ ] Verify question creation, options and protected answer keys.
- [ ] Verify exam creation, publishing and candidate assignment.
- [ ] Verify timed exam start/resume, autosave and deadline enforcement.
- [ ] Verify objective scoring, manual marking, result release and candidate result privacy.
- [ ] Verify analytics, CSV exports and invigilation.
- [ ] Complete security review and concurrent-candidate testing.
- [ ] Obtain approval before changing the production domain.

Production remains on its existing deployment until the migration is approved and all tests pass.
