# ETHAN CBT — Computer-Based Testing

**Product:** ETHAN CBT  
**Institution:** Ethan Digital Academy  
**Tagline:** PREPARE. ASSESS. EXCEL.  
**Production domain:** https://cbt.ethandigitalacademy.org

ETHAN CBT is an institution-scoped computer-based testing platform for question authoring, examination delivery, candidate management, marking, results, analytics and invigilation.

## Current architecture

- Frontend: Vite static web application / installable PWA
- Hosting: Vercel
- Authentication: Neon Auth (Better Auth)
- Database: Neon PostgreSQL 17
- Browser data access: Neon Data API through the Neon Supabase-compatible client adapter
- Institution: Ethan Digital Academy (`ethan-digital-academy`)

Only public service endpoints belong in `config.js`. Never place database passwords, privileged API keys, service credentials or private tokens in browser code.

## Workspace features

- Email/password registration, sign-in, sign-out and password recovery
- Institution membership and role-based navigation
- Roles: owner, administrator, question setter, invigilator, examiner and candidate
- Overview dashboard and subject management
- Reusable question banks and question authoring
- Six question types: single choice, multiple choice, true/false, short answer, fill in the blank and essay
- CSV question template and bulk import (up to 500 rows per batch)
- Exam creation, scheduling, draft/publish flow, question selection, shuffle settings and candidate assignment
- Candidate exam list, server-controlled timing, session resume, answer autosave and reconnect retry
- Answer review, unanswered/flagged summary and submission
- Objective scoring, examiner marking, result release and CSV export
- Performance analytics, print report and CSV export
- Live session and integrity-event monitoring
- PWA install prompt and service-worker application shell

## Security and assessment integrity

The Neon database currently contains 17 application tables. A live metadata audit confirmed RLS is enabled on all 17. The 13 application RPCs are present and configured as security-definer functions with fixed search paths. Their individual authorization and session checks still require role-by-role negative and positive testing.

Candidate question snapshots are delivered through the exam-session RPC. Correct answer keys are stored separately. Candidate answer writes, session timing, submission and objective scoring are handled through database functions. Candidate result visibility is gated by release state. Browser visibility and network events are signals for human review, not proof of misconduct.

## Current deployment workflow

- Work branch: `feature/neon-backend`
- Vercel project: `ethan-cbt`
- Preview alias: https://ethan-cbt-git-feature-neon-backend-pastor-abayomi-bible-stories.vercel.app
- Production domain remains separate and unchanged.
- Build: `npm run build`
- Output directory: `dist`

Do not merge the open migration pull requests, change production aliases, or move the production domain without explicit approval.

## Verified limitations / outstanding work

- Browser end-to-end testing with real owner, administrator, question setter, examiner, invigilator and candidate accounts is not yet complete.
- The Neon database currently has no subjects, banks, questions, exams, assignments, sessions, answers or results. Only the institution and one membership record are present, so complete exam workflows cannot be proven against populated data yet.
- The Vercel READY state confirms a successful deployment/build, not successful end-to-end workflows.
- QTI 3.0 import/export and random question-pool selection are not yet implemented.
- No full offline exam delivery; server authentication, timing, saving and submission require connectivity.
- No accredited remote-proctoring integration or guarantee against cheating.
- Question-level psychometric indices require suitable response data and validation.
- Formal WCAG 2.2 AA, penetration, privacy and concurrent-candidate load testing remain outstanding.

## Database migrations

Numbered Neon SQL migrations live in `database/neon/`. Read `database/neon/README.md` before applying any migration. Never replay an existing migration against the live database without first checking its effects and current schema. Preserve existing institution, membership, exam and financial/audit records.

## Development

```bash
npm install
npm run build
```

Review `docs/DEPLOYMENT-CHECKLIST.md` before release. Preview must pass functional tests before any production cutover.
