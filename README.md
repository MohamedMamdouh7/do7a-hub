# Do7a Hub (Flutter)

Bilingual (Arabic RTL / English LTR) local-first personal life operating system built with **Flutter** — **Android first**, **Web ready**.

## Modules (9)
1. **My Day (`اليومي`)** — Starry Night atmospheric hero, greeting, XP/Level bar, streak badge, daily progress ring, 7-day activity chart, quick metrics, today's tasks, quick habit check-ins, pinned notes, Pomodoro focus timer, privacy mode.
2. **Tasks & Goals (`المهام والأهداف`)** — Priority/category tasks with filters, toggle/delete tombstones, and goals with progress sliders.
3. **Habits & Health (`العادات والصحة`)** — Habit360-inspired Done & Freeze/Skip check-ins, streaks, 7-day strip, and workout log.
4. **Finance (`المالية`)** — Exact integer minor-unit arithmetic (piastres/cents — never floating-point), month switcher, net balance, savings rate, daily safe spend, effective-dated fixed monthly recurring rules, bills/installments, savings goals, and privacy masking.
5. **Learning Hub (`التعلم والبطاقات`)** — Subject tracks with study session logging and SM-2 spaced repetition flashcards.
6. **Knowledge Vault (`خزنة المعرفة`)** — Notes with search, pin-to-dashboard, favorites, and soft deletion.
7. **Home Management (`إدارة المنزل`)** — Plant watering schedule, shopping list, and maintenance tracker.
8. **Integrated Calendar (`التقويم الموحد`)** — Unified timeline of upcoming events, pending tasks, and unpaid bills.
9. **Settings (`الإعدادات`)** — 5 signature themes (`Dark Blue`, `Dark`, `Purple`, `Pink`, `Light`), Arabic/English toggle, currency selector, privacy mode, JSON backup/restore via clipboard, local sync operation log inspector, and sample data loader.

## Visual Alignment
Takes inspiration from previous projects (`Habit360-Personal` & `do7a-finance`):
- 5 curated themes with `Dark Blue` default (`#0E1621` / `#182433` / `#00BFA5` teal / `#6C72FF` indigo)
- `StarryNightHeader` custom painter backdrop
- Bilingual Arabic RTL + English LTR ergonomics
- Tabular figures for financial numbers & privacy mask toggle

## Android Release Signing
All release APKs are signed with the same persistent release keystore (`alias: do7a_hub`) so future updates install smoothly over previous versions without signature mismatch.
- **Package ID:** `com.do7a.hub`
- **SHA-256:** `C9:09:29:DE:03:29:93:F2:15:D5:70:42:DF:AB:26:3E:E6:4E:DC:CB:62:9F:1A:41:D9:FD:83:EE:E5:AA:E0:A2`
- **SHA-1:** `B6:DF:87:8E:8B:3B:F7:D6:C7:42:BE:30:F4:06:6C:06:9D:9E:D5:B8`

*(The `.jks` keystore and `android/key.properties` are never committed to Git.)*

## Local Build
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
