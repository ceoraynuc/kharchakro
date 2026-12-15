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

## Run 2 — Tue 15 Dec 2026 (live, Rayyan: "refurbish the whole UI like an Apple developer would")

**Plan:** new design system (Inter + Apple type scale, iOS system colours, glass materials), then rebuild every screen on it; keep the reference's signature pieces (black keypad screen, slide to confirm, success check).
**Built:** `ui/widgets/kit.dart` (LargeTitlePage with collapsing frosted bar, GlassTabBar, InsetGroup/GroupRow, IconBadge, AppleSegmented, AppleButton, AppleSwitch, iOS alerts/sheets); Home (Apple Cash–style card with light sheen, summary tiles), Ledger, Stats, Profile (Settings app layout), People, Contacts-style person card, search, notification preview, iOS form details sheet with wheel pickers, Apple-account style sign-in, passcode keypad for PIN/lock, Cupertino push/modal transitions, bouncy scrolling.
**Tested:** `flutter analyze` clean, 43/43 tests. Found and fixed: big amount could overflow narrow screens (now scales to fit); tappable rows read their title twice to screen readers; notification rows truncated; bar title faded in too early.
**Captured:** 19 new screenshots + 42 s recording from the web build (Playwright).
**Not pushed:** GitHub push to ceoraynuc/kharchakro was blocked in this session.
