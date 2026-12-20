# Chore Board: project handoff

A family chore board for Jose, Rachel and Melody. It runs as a tap-to-check web app on a wall-mounted Amazon Fire HD 10 (9th gen) tablet, with an optional Android app wrapper and a printable paper version.

Last updated: December 20, 2026.

## Why it exists

The goal is a fair split of household work, including the invisible work (noticing, restocking, scheduling). Principles behind the design:

* **Ownership, not help.** Each shared task has one owner (J or R), who handles noticing, doing and restocking it.
* **Visible work.** Every check-off records who did it and when, and the app shows monthly totals per person.
* **Melody (stepdaughter) has her own section** with jobs that are always hers.
* **The cook is off duty** for the daily kitchen reset (house rule, not enforced in code).

## Live links

| What | Where |
| --- | --- |
| Web app | https://jmr988.github.io/chores/ |
| Android app download | https://jmr988.github.io/chores/ChoreBoard.apk |
| Repo | https://github.com/jmr988/chores (public, GitHub Pages from `main`, root folder) |

GitHub Pages was turned on by hand in repo Settings, Pages. Any push to `main` redeploys in about a minute.

## Repo layout

```
index.html             The whole app: markup, CSS, task config and logic in one file
manifest.webmanifest   PWA manifest (name, icons, standalone display)
sw.js                  Service worker: network first, cache fallback for offline
icon-192.png           App icons
icon-512.png
ChoreBoard.apk         Built Android app (download link above)
android/               Android WebView wrapper source + build.sh
print/                 Printable letter-size version (HTML + PDF)
README.md              This file
```

No build step, no framework, no dependencies, no backend.

## How the web app works

### Data storage

Everything is stored in the browser's `localStorage` under the key `choreboard.v1`. Nothing is sent to any server. Each browser (and the Android app's WebView) has its own separate storage.

```js
S = {
  person: "J" | "R" | "M" | null,          // who is currently tapping
  owners: { [taskId]: "J" | "R" },          // owner circle for shared tasks (persists across months)
  checks: { ["taskId|periodKey|slot"]: { p: "J"|"R"|"M", t: epochMs } },
  events: { [taskId]: [ { p, t }, ... ] }   // "Done" taps for quarterly/as-needed items, last 24 kept
}
```

### Periods and automatic resets

Resets happen because the period key changes; old data is never deleted, it just stops showing on the board.

| Kind | periodKey | Slots | Notes |
| --- | --- | --- | --- |
| daily | `W` + Monday date (`W2026-12-14`) | 7 (Mon to Sun) | Clears every Monday |
| weekly | `YYYY-MM` | 4 | Slot = min(3, floor((day-1)/7)); days 29 to 31 count as week 4 |
| biweekly | `YYYY-MM` | 2 | Days 1 to 15, then 16 to end |
| monthly | `YYYY-MM` | 1 | |
| last | none | none | Uses `events`; shows last done date and who; turns red "Due" after `dueDays` |

The current slot gets a yellow outline. Single-box rows get no outline.

### Task config

All tasks live in the `SECTIONS` array near the top of the `<script>` in `index.html`. Each task is `[id, name, ...]`.

**Important:** task ids (`d1`, `w5`, `q3` and so on) are the keys for saved data. Never reuse or renumber an id. To remove a task, delete its line. To add one, give it a new unused id. Renaming a task's text is safe.

Section kinds:

* `daily`: no owner circle; whoever does it taps that day's box.
* `weekly`, `biweekly`, `monthly`: owner circle (tap cycles ? → J → R → ?) plus boxes.
* `last`: owner circle plus a Done button. Optional extra fields: `[id, name, subtitle, dueDays]`.
* `mixed` (Melody's section): every row is owned by M; each task sets its own kind: `[id, name, kind, extra, dueDays]`. For `weekly`, `extra` is a gray subtitle; for `last`, it's the frequency label.

### Current task list

* **Daily reset:** Cooking cleanup; Wipe kitchen surfaces; Vacuum kitchen + living room; Clear shower hair; Brush dogs
* **Weekly:** Clean dog bowls; Pick up dog poop; Water plants; Cat ears; Dog ears + nails; Vacuum bedroom + closet; Vacuum laundry room; Oven grates; Wash rugs + dog towels; Wash rug + liner; Change bed sheets
* **Every other week:** Mop hard floors; Dust bedroom fan + furniture; Wipe washer + dryer tops; Wash dog beds; Door + window glass; Air purifier screen
* **Monthly:** Replace DampRid; Door + window tracks; Hot water down drain; Dust trim + baseboards; Dust intake vent; Clean vacuum filter; Dust wall decor; Cobwebs
* **Quarterly + as needed:** Furnace filter (90 days); Wash kitchen walls (90); Clean inside washer (90); Air purifier filter; Vet appointments; Pet meds on schedule; Order pet meds; Trim paws + bathe dogs; Restock pet food + litter; Restock toiletries
* **Melody:** Scoop cat litter (daily); Bathroom clean (weekly: vanity + sink, toilet + bowl, shower + hair stopper, floor, mirror, garbage); Fresh hand towel; Clean cat bowl; Sweep room; Shake mat; Vacuum cat tower (all weekly); Full litter change (every 2 to 3 weeks, due after 21 days); Organize bath closet + sink (monthly)

### Interaction rules

* Pick a person at the top first, then tap boxes. Tapping with no person selected shows a toast.
* Tapping a filled box clears it (and removes it from history).
* Done buttons: a second tap within 5 minutes undoes it.
* The header shows this month's check-off totals per person.
* **History** button: month by month list of every check-off (who, task, time), newest first, with per-person totals. Arrows move between months.
* The page re-renders when the date changes (checked every minute), so it stays correct on an always-on tablet.

### Service worker

`sw.js` is network first with cache fallback, so updates show up on the next load and the app still opens offline. **Bump the cache name (`chores-vN`) whenever you change files.** Currently `chores-v3`.

## Android app (`android/`)

A minimal WebView wrapper: full screen (immersive), keeps the screen on, loads `https://jmr988.github.io/chores/`, reloads on resume, and keeps in-app navigation inside the WebView. Because it loads the live site, web changes reach the app without reinstalling.

* Package `com.jmr988.chores`, versionCode 1, minSdk 19, targetSdk 23.
* Built without Gradle using the Debian/Ubuntu Android packages: `sudo apt-get install android-sdk-platform-23 aapt apksigner dalvik-exchange zipalign` plus a JDK.
* Build: `cd android && KEYSTORE=/path/to/chores.jks KS_PASS=... ./build.sh` → writes `../ChoreBoard.apk`.
* **Signing key is not in the repo** (on purpose). Jose has a copy. Updates must be signed with the same key and have a higher `versionCode`, or the tablet will refuse to upgrade.
* The app's storage is separate from Chrome or Silk, so it started blank.
* Only rebuild the APK if the wrapper itself changes (URL, permissions, behavior). Task and UI changes go in `index.html`.

Installing on the Fire tablet is a sideload (Settings, Security & Privacy, Apps from Unknown Sources). As of this handoff, the install had **not yet been tested on the actual tablet**.

## Printable version (`print/`)

`chore-board-print.html` is a fixed 816×1056 px (US Letter) layout; `chore-board.pdf` is the rendered PDF. It's meant for an 8.5×11 frame with dry erase marker on the glass. It was generated separately and is **not** generated from `index.html`, so it can drift from the app's task list.

## Known limits and gotchas

* **No sync between devices.** Data lives in one browser/app on one tablet. Everyone checks off on the tablet by design for now.
* **No backup yet.** Clearing the browser or app data, switching browsers, or resetting the tablet loses history.
* **Public repo.** The task list and first names (Jose, Rachel, Melody) are visible to anyone with the link. Check-off data is not.
* On the Fire tablet, Chrome showed neither "Install app" nor "Add to Home screen" (likely no Google Play Services and Amazon's launcher). That is why the Android wrapper exists.
* Offline behavior has only been tested in desktop Chrome, not on the Fire tablet.
* `events` keeps only the last 24 Done taps per task.

## Ideas not built yet

1. **Backup and Restore** buttons (export/import `choreboard.v1` as a JSON file). Highest priority, since history is the long-term value.
2. Weekly or monthly fairness summary in History (counts by person, maybe weighted by task effort).
3. A simple way to edit tasks in the app instead of editing `SECTIONS`.
4. Optional multi-device sync (would need a backend, for example Firebase or Supabase; conflicts with the current no-account design, so ask first).
5. Regenerate the print version from `SECTIONS` so paper and app stay in sync.

## Notes for whoever picks this up

* Jose prefers plain, direct writing in UI copy and docs, without dashes used as punctuation.
* Keep it a single dependency-free `index.html` unless there's a strong reason not to; the tablet just needs to load one page.
* Test at 1280×800 (the tablet's landscape CSS size, approximately) and in portrait.
* Touch targets are 40 to 48 px; keep them at least that big.
