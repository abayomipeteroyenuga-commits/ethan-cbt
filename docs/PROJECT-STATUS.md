# ETHAN CBT — Project status

**Status date:** 29 November 2026  
**Production:** unchanged  
**Active development:** `feature/neon-backend`

## Infrastructure

- Vercel project: `ethan-cbt`
- GitHub repository: `abayomipeteroyenuga-commits/ethan-cbt`
- Preview alias: https://ethan-cbt-git-feature-neon-backend-pastor-abayomi-bible-stories.vercel.app
- Neon project: `ETHAN CBT`
- Neon database: `ethan_cbt`, PostgreSQL 17
- Institution: Ethan Digital Academy

## Latest preview change

Commit `3f08b29f6a9c09b26b6df6930155da279b61307e` fixes two schema mismatches:
1. Exam creation writes `pass_mark` and `show_results`, matching the Neon schema.
2. Performance analytics reads `pass_mark`, matching the Neon schema.

Vercel deployment `dpl_FM3KNfseQdaEm9fEkakFPnKJquVe` reached **READY** on the preview branch.

## Live database audit

- 17 application tables found.
- RLS enabled on all 17 application tables.
- 13 core application RPCs found.
- Core RPCs are security-definer functions with fixed search paths.
- One institution and one active membership record exist.
- No subject, question bank, question, exam, assignment, session, answer or result records exist yet.

RLS being enabled is a positive baseline, not proof that every authorization path is correct. Function-by-function and role-by-role testing remains required.

## Feature inventory

Present in source: identity and membership, role-aware workspace, overview, subjects, question bank, CSV import, exam authoring/publishing, candidate assignment, candidate exam runner, answer autosave/reconnect, review-before-submit, objective scoring, manual marking, result release, analytics, live invigilation, settings and PWA install support.

## Known gaps

- Authenticated browser testing across all six roles is not complete.
- Real exam lifecycle tests cannot yet be completed against populated records.
- QTI 3.0 import/export is not implemented.
- Random question-pool selection by topic/difficulty is not implemented.
- No full offline exam mode or accredited remote-proctoring integration.
- Formal WCAG 2.2 AA, penetration, privacy and load testing are outstanding.
- Exam creation and question linking are separate writes; transactional creation should be considered to prevent a draft exam being left behind if question linking fails.

## Pull requests and production

PR #1 (analytics) and PR #2 (Neon backend migration) remain open. PR #2 depends on PR #1. Neither is merged. Production domain and deployment have not been changed.

## Release condition

Preview must pass positive and negative role tests, a complete exam lifecycle, answer recovery, marking, release, analytics, security and load checks before production cutover.
