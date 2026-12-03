# Beta 1 — desktop acceptance checklist (fictional data only)
- Build: flutter pub get; flutter analyze --no-fatal-infos; flutter test; flutter run -d macos / windows.
- Profiles: create A/B, sign out, wrong password, show/hide password, password change, recovery code single use, delete disposable profile, auto-lock 10 min. Confirm no cross-profile records.
- Security: inspect fresh DB header, reject unkeyed access, backup/restore, wrong backup password, migration from alpha 13–17 using copies. Legacy plaintext must be addressed before real data.
- School: create two institutes with same class/year/section, add fictional student, correct name, transfer, close enrollment, historical judgment, add intermediate period, archive and advance.
- Planner: add/edit lesson, conflicting time rejected, mark completed, filter classes, link/open saved document, reopen app.
- Documents: manual and AI worksheets, math correctness, real table, local PNG/JPEG, save template, reuse, PDF and Word student/teacher outputs, print preview, no student solution leaks.
- Offline: after model downloaded disconnect internet, restart and generate. Verify no remote services needed.
- UX: 800x600, 1280x800, large window; keyboard tab, resize, compact navigation, all routes and dialogs. No clipping or overflow.
- Windows: clean machine installer test deferred to RC; macOS local sandbox setting unchanged.
Beta 1 introduces shared theme, navigation and dashboard. Individual module interaction redesign remains iterative; no production readiness claim. Record OS, build SHA and each pass/fail with reproduction steps.