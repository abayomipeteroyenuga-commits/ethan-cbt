# ETHAN CBT — Preview and release checklist

## Current environment

- Preview branch: `feature/neon-backend`
- Preview alias: https://ethan-cbt-git-feature-neon-backend-pastor-abayomi-bible-stories.vercel.app
- Production domain: https://cbt.ethandigitalacademy.org
- Backend: Neon Auth + Neon PostgreSQL 17 + Neon Data API
- Production must remain unchanged until explicit approval.

## Build and deployment

- [ ] Install dependencies and run `npm run build`.
- [ ] Confirm Vercel preview deployment is READY and the commit matches the branch head.
- [ ] Review deployment build logs for warnings and errors.
- [ ] Verify app entry, styles, JS modules, manifest, icons and service worker load.
- [ ] Verify custom domain and HTTPS only during an approved production cutover.

## Identity and roles

- [ ] Owner sign-in and sign-out.
- [ ] Registration, email verification and password recovery.
- [ ] Owner bootstrap restricted to the pre-authorised account.
- [ ] Assign existing accounts to candidate, question setter, examiner and invigilator roles.
- [ ] Verify administrator cannot grant owner/admin privileges.
- [ ] Verify suspended members cannot access institution workspaces.
- [ ] Verify users with no membership cannot access institution records.
- [ ] Verify each role's allowed and denied pages/actions independently.

## Authoring and examinations

- [ ] Create, list and validate a subject.
- [ ] Create a question bank.
- [ ] Create each supported question type and verify answer-key protection.
- [ ] Import valid and invalid CSV rows; verify row-level error reporting.
- [ ] Create an exam with questions and verify the saved pass mark and immediate-result setting.
- [ ] Verify invalid or empty exam question selections are rejected.
- [ ] Publish and assign an examination.
- [ ] Verify scheduled open/close windows and maximum attempts.
- [ ] Verify shuffle questions, shuffle options and allow-backtrack settings.

## Candidate exam delivery

- [ ] Candidate sees only assigned exams.
- [ ] Start and resume exam; server deadline is authoritative.
- [ ] Verify candidate receives no answer keys or other candidates' data.
- [ ] Test all objective and written response types.
- [ ] Test autosave, rapid navigation, refresh, disconnect and reconnect.
- [ ] Verify review counts and flagged-question navigation.
- [ ] Verify submission flushes latest answers and duplicate submissions are safe.
- [ ] Verify automatic submission at deadline.
- [ ] Verify candidate cannot see unpublished results.

## Marking, reporting and supervision

- [ ] Examiner can access only permitted institution submissions.
- [ ] Manual marks cannot exceed question maximum.
- [ ] Verify pending manual marking, final score calculation and result release.
- [ ] Candidate sees only their own released results.
- [ ] Verify analytics loads against actual Neon columns and uses exam pass marks.
- [ ] Verify analytics filters, print and CSV export.
- [ ] Verify live invigilation sessions and event history are institution-scoped.
- [ ] Treat browser events as review indicators, not proof of misconduct.

## Database and security

- [ ] Confirm RLS remains enabled on all 17 public application tables.
- [ ] Review all grants and RLS policies after schema changes.
- [ ] Review each SECURITY DEFINER function's caller, role, institution and session checks.
- [ ] Verify no candidate can read question answer keys, other candidates' answers or unreleased results.
- [ ] Verify no client-side database password, secret key or privileged token is shipped.
- [ ] Test cross-institution access denial.
- [ ] Perform penetration testing, privacy review and concurrent-candidate load testing.

## International readiness

- [ ] Map assessment lifecycle controls to ITC/ATP technology-based assessment guidelines and ISO/IEC 23988.
- [ ] Implement and test QTI 3.0 item/test interoperability.
- [ ] Conduct WCAG 2.2 AA keyboard, screen-reader, contrast, focus and target-size review.
- [ ] Provide documented accommodations and extra-time handling.
- [ ] Validate assessment fairness, scoring rules and item quality.
- [ ] Establish incident review, appeals and audit procedures.

## Release gate

Do not merge the open pull requests or change production hosting/domain until all critical workflows pass with real test accounts, populated test data and recorded evidence. A successful build alone is not a release approval.
