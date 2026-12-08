# Progress log (plan → build → test → re-plan)

## Run 1 — Tue 8 Dec 2026 (scheduled task)

**Plan:** Flutter app (Riverpod, Drift) copying the monochrome money-app reference; local auth + Firebase flag; debts with FIFO repayment; offline notifications incl. 2/4/7-day roasts; CI for APK + iOS; real screenshots + video.

**Loop 1 — build:** all features written; `flutter analyze` clean.
**Loop 1 — test:** 43 tests (unit: balances, FIFO repayments, settle-up, split, scheduled items, notification planner, roasts, money/keypad, local auth, SQLite repo/backup/CSV; widget: onboarding→sign-up→home, wrong password, lend→slide→success→balance, settle up, settings toggles).
Issues found and fixed:
- collapsing header child didn't fill its extent → invalid sliver geometry (caught by widget tests);
- nav pill overflowed by 2 px; rolling numbers could overflow at large sizes → FittedBox;
- duplicate screen-reader labels ("Lend, Lend") → `excludeSemantics` on labelled buttons;
- logo stretched to full width on auth screens (caught in screenshots);
- onboarding card stretched to full height.

**Loop 2 — visual check:** 19 screenshots + 40 s recording from the web build (Playwright), compared against `design-reference/frames-money/`. Matches: black header + light sheet, Give/Take toggle, quick people row, round actions, Scheduled card with date badges, Activity by day with Pending/Overdue tags, black amount screen with keypad, chips and slide-to-confirm, success screen with popping check and details card, floating nav pill.

**Blocked in this run:**
- GitHub repo `ceoraynuc/kharchakro` was not attached to this scheduled run, so nothing could be pushed and CI could not run.
- Local Android build: Maven Central kept answering HTTP 429 (rate limit) through the sandbox proxy, so Gradle could not download the Android Gradle plugin. The APK must come from CI.
- iOS build not verified (needs macOS; covered by the CI job).
