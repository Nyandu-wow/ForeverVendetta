# Forever Vendetta

## 0.4.6

- Field Dossier console: left rail, stone grounds, bronze hairlines, and cream type. World remains the default `/fv` tab.
- Enemy ledger adds sort, compact rows, and list Delete. Stance chips stay readable and clear of Delete.
- Profile reads reports first. Honesty stays Logged / Opinion / Guessed. Class colour paints a name only after a visible sighting this session.
- Window code is split into state, ledger, editor, friends, alerts, and shell.
- Reports, trust, whispers, and SavedVariables stay compatible.

## 0.4.5

- Friends and Alerts now refresh in their own files. The window shell only paints headings, nav, and the footer.
- Ledger search and filters live with the list grouping. Unused parchment paint is gone. Reports, trust, whispers, and SavedVariables stay compatible.

## 0.4.4

- Window code is split into shared state, ledger, editor, and shell. Reports, trust, whispers, and SavedVariables stay compatible.
- Dead list-page leftovers no longer reset a hidden page counter. Friends-list picker rows keep the same 28px height after refresh.

## 0.4.3

- Buttons have more space between them on the ledger, profile, Alerts, Overview, banner, and warning plate.
- Reports, trust, whispers, and SavedVariables stay compatible.

## 0.4.2

- Last-seen stamps skip a SavedVariables rewrite when the same listed enemy stays visible in the same zone for under 15 seconds.
- Opening Friends or Alerts no longer walks every nameplate just to refresh the window.
- Reports, trust, whispers, and SavedVariables stay compatible.

## 0.4.1

- Field Dossier polish: enemy names take Warcraft class colour after a visible sighting this session. Ledger rows indent only when class or race icons are present.
- Enemy profile honesty is three coloured lines: Logged, Opinion, Guessed. Mixed-stance copy stays on the Opinion line.
- Search placeholder teaches the ledger language. Hover lifts a row. Compact Delete stays inside the shorter row.
- Leftover “blacklist” copy is now enemy ledger language. Reports, trust, whispers, and SavedVariables stay compatible.

## 0.4.0

- Field Dossier identity: stone grounds, bronze hairlines, cream type, and stance colors that stay Avenge / Avoid / Watch. Reports, trust, whispers, and SavedVariables stay compatible.
- Enemy ledger adds sort (last seen, name, stance), compact rows, and column labels. Overview lists mixed-stance enemies and the last warning this session.
- Default Dusk theme is the Field palette. Other themes keep their grounds. New settings `ledgerSort` and `ledgerCompact` default safely on old installs.
- Overview mixed reports stay per World or Battlegrounds list. Empty World copy allows a private list. List D/K is labelled guessed.

## 0.3.1

- Each World and Battlegrounds row has **Delete** for reports you wrote. Click twice to confirm. Friends' reports stay.

## 0.3.0

- New console shell: custom window chrome, left rail navigation, and a wider 960×620 stage. Reports, friends, settings, and whispers are unchanged.
- Enemy rows are dossiers (name, stance chip, last seen). The profile card reads reports first, then edits.
- Warning banner is a cinematic plate. Detection, privacy, and SavedVariables stay the same.

## 0.2.1

- Window themes: Dusk, Parchment, Alliance, Horde, Night, and Ember. Pick one on Alerts or `/fv theme`. The choice is saved locally and does not change reports or sync.

## 0.2.0

- Intelligence shell: 880×600 window, Overview control-room, longer names, status strip, and Logged / Opinion / Guessed labels on the enemy profile.
- Sightings now store Unix time so last-seen ages survive `/reload`. Older GetTime stamps show as “earlier session”.
- PARTY_KILL credits confirmed players only. Two-word NPC names no longer become score rows.
- The fallback `forever` SavedVariables bucket merges into the live realm once the real name is readable.
- Sightings record even when alerts are off for the current place. Arena scores and sightings no longer crash on a nil place suffix.
- Corrupt report rows are skipped. Escape in a text field still leaves the field first.

## 0.1.55

- Shell overhaul: larger window (760×520), wider list and detail card, shared content grid for World/BG/Friends/Alerts.
- Enemy list shows more rows with clearer filters; detail toolbar is Edit · Pin · Mute; report editor has a taller reason box and a single action row.
- Heading simplified to Vendetta; empty states and history titles shortened.

## 0.1.54

- Instrument UI pass: dusk layered grounds, cream text ladder, one ember accent, 1px hairlines, quiet segment tabs, flat dusk warning plates.
- One-focus copy: shorter empty states and feedback; banner heading is the stance (or Listed); killer offer asks "Add this killer?".
- Dropped spellbook parchment panels and PaperDoll tab art so the window reads deliberate over the game world.

## 0.1.53

- Gold reports now also queue a place-only whisper so older friends still receive the listing; same-revision packets can enrich gold afterward. Hello digests ignore gold so mixed versions stop thrashing sync.
- Pin lives on the read card only (no longer overlaps the gold field while editing).
- Gold field rejects non-numeric input instead of silently saving 0.

## 0.1.52

- Warning banner now shows the gold promised (highest among matching reports).
- Fix: report validation no longer reads the gold field before confirming the packet is a table; bad or out-of-range gold is rejected instead of clamped.

## 0.1.51

- Quick reason chips on the report editor: Camped, Killed me, Ganked, Body camp.
- Local **Pin** / **Pinned** filter: pinned enemies sort to the top of World/BG lists (not shared).
- Optional **gold promised** on a report (text only, no mail/COD). Synced to trusted friends when above 0; omitted from the whisper when 0 so older clients still accept the packet.

## 0.1.50

- Chip contrast: selected Avenge/Avoid/Watch and filter buttons keep cream/gold labels; stance color only on the underline (no more red-on-dark-wood text).
- Page veil eased a notch so cream text stays crisp; text fields are a softer inset instead of a black bar.

## 0.1.49

- Softer contrast: the spellbook page is veiled down to a warm brown so it sits with the dark frame, and page text is cream instead of dark ink on a glowing sheet. Text fields are a soft inset instead of a black bar.
## 0.1.48

- Readability pass on the Forever skin: light text inside the dark search/name/reason fields (was dark ink on near-black); sepia section headings on parchment instead of washed-out gold; dark Professions-style inset behind the parchment pages so frame text, feedback, and tabs stay legible; error feedback in bright red.
- **Back to reading** moved to the title row (it overlapped the Avoid/Watch stance buttons).
- Escape inside a text field only leaves the field; a second Escape closes the window (typed notes no longer vanish).
- Banner **Open** shows the enemy's reports (read mode) instead of jumping into the editor. Death-offer **Open /fv** uses the normal draft path.
- Friends tab: sync status no longer repeated in the footer; "heard from" status in green.
- Layout fix: removing your only report switches straight back to the form layout.

## 0.1.47

- Forever UI blend: keep stock `BasicFrameTemplateWithInset` chrome; spellbook parchment panels; dark brown ink; wood/bronze buttons; PaperDoll character-sheet tabs; parchment warning banner.

## 0.1.46

- Enemy list scrolls (no page Previous/Next). Pool up to 60 rows.
- Selecting an enemy opens a **read-only detail** card (reports first). **Edit my report** / **Add your report** opens the form; **Back to reading** returns. Save returns to detail.

## 0.1.45

- Quiet notepad GUI: flat charcoal wash (no rock tile / metal dress), underline tabs, denser enemy list (8 rows).
- Window position remembered after drag (SavedVariables).
- Banner v2: flat plate, plate does not capture mouse, **Open** + **Mute** buttons, queue of up to 3 alerts with “+N waiting”.

## 0.1.44

- GUI S0: Muted filter id was the broken literal `UI.MUTED` — now `MUTED`. Empty-list copy no longer says `ctx.filter`. `selectEnemy` / `refreshEditor` are local (no leaked globals).
- Opaque charcoal panels under World/BG list+editor, Friends, and Alerts so muted text is not on the rock tile.
- `/fv probe` prints Present/Missing for ScrollBox, SetAtlas, SetResizeBounds, UI_SCALE_CHANGED, CreateFont (S1 research helper).

## 0.1.43

- Friends tab: game-friends name picker scrolls and can show up to 12 readable First Last names (was a hard cap of 4).

## 0.1.42

- Forever identity is First Last. When realm APIs are empty/secret, fall back to `Forever` so init is not blocked — realm is only an internal storage key, not a player-facing requirement.

## 0.1.41

- Fix init never becoming ready when `GetUnitName(..., true)` returns `First Last-RealmLabel` that does not match the local realm string (identity rejected the hyphen). Strips the suffix; prefers UnitName-style APIs first.
- `/fv` retries init and rebuilds minimap/hooks if login was too early; clearer unread realm/name messages.

## 0.1.40

- Split `UI/Window.lua` into tab modules: `Widgets`, `Banner`, `Friends`, `Alerts`; window shell uses shared `ctx` (`A._win`) and `A.UI` helpers. No behavior change intended.

## 0.1.39

- `/fv status` adds current place, messaging hold (clear / combat lockdown / restricted), and sighting count.
- Seen filter copy: sightings are local SavedVariables, not “this weekend only.”
- Dropped unused session `A.lastSeen` (sightings already use `A.recordSighting`).

## 0.1.38

- `/fv status` shows muted count and world/BG/arenas toggles for soak checks.
- Class icons are Forever Vanilla only (no Death Knight).
- Friend-report history uses more editor height when the attacker strip is hidden.
- Acceptance checklist covers race icons, banner Mute, and `/fv status`.

## 0.1.37

- Enemy list filters: **Muted** and **Seen** (plus existing stance chips).
- Warning banner **Mute** silences alerts for that enemy locally; reports stay.
- Shared stance labels via `A.stanceLabel` (Detect / Tips / chat).

## 0.1.36

- Race icons use Forever's character-create atlas coords (Horde on the second/fourth rows). Tauren no longer paints as Draenei.

## 0.1.35

- Indexed `A.match` by enemy First Last (rebuild on report/friend changes) so the 1 Hz detect path does not walk every report bucket.
- One nameplate pass per tick: badges and alerts share `A.detect` (no double plate match). Badges still update when alerts are place-gated off.

## 0.1.34

- `/fv trust` and inbound enemy reports require a Forever **First Last** name (same rule as the Friends UI). Single-token names are rejected.

## 0.1.33

- Friends-first empty World state with **Open Friends**; editor history no longer overlaps recent attackers.
- Friends sync health strip; Confirm removal / Confirm remove labels; Alerts Extras tooltips; clearer party/raid announce wording.
- README honesty: optional party announce leaves friends-only; chat vs sound/banner; local D/K.
- Login sync once (no LOGIN+PEW double sync); minimap drag OnUpdate only while dragging; `.pkgmeta` ignores `.cache` / npm.

## 0.1.32

- Enemy list shows last seen on each row and sorts recently seen enemies to the top.
- Right-click an enemy player: **Add to Forever Vendetta** (Classic unit menu and modern menus when available).
- Muted enemies show “muted” on the list row.

## 0.1.31

- Dropped Guessed/Logged labels from UI copy; death-offer and attacker notes read naturally.

## 0.1.30

- Removed redundant Alerts copy explaining arenas vs dungeons/raids.

## 0.1.29

- Version shown in the window title, bottom corner, and `/fv status`.
- Alerts tab cleaned up (grouped left column, no overlapping slider labels, denser sound grid).
- Warning sounds: added Quest and Coin (built-in Classic kits).

## 0.1.28

- Arena alerts are arenas-only. Dungeons and raids never warn, even with the arenas toggle on (`/fv arenas`).

## 0.1.27

- Death **Add killer** offer only for confirmed enemy players (Player GUID, non-mob damage meter, or live enemy player unit). PvE monster deaths no longer pop the dialog.

## 0.1.26

- Alerts tab layout: no overlapping controls; extras fit inside the panel. Instance option clarified for arenas.

## 0.1.25

- **Mute alerts** for a listed enemy without withdrawing reports (`Mute alerts` / `/fv ignore`). Local only.
- Opt-in **party/raid announce** on listed sightings — short name + stance only, never the reason.
- **Nameplate V mark** for listed enemies (grey when muted).

## 0.1.24

- Enemy unit tooltips show Forever Vendetta stance and reason when the player is listed (opt-out on Alerts).
- **FV** button on the target frame opens a report draft for the current enemy (FV* if you already reported them here).
- **Recent attackers** strip (Guessed from death recap / targeting you) with one-click report drafts.

## 0.1.23

- After a death, offer **Add as Avenge** for the guessed killer from death recap / damage taken (opt-out on Alerts). Guessed — never auto-added.
- Listed enemies remember **last seen** zone and time (Logged) for tooltips after a nameplate / target / focus / mouseover hit.

## 0.1.22

- Separate **World** and **Battlegrounds** tabs, each with its own enemy list and notes.
- Local death/kill tallies (D/K) from death recap, damage meter, and PARTY_KILL — Guessed, not combat-log truth, and not shared over whispers.
- Alerts only fire for enemies listed on the matching place tab (World vs BG).

## 0.1.21

- Friends can pick a readable First Last name from your in-game / Battle.net friends list. That only fills the name; mutual trust is still required.
- Alerts split open world, battlegrounds, and other instances. Warnings show `[World]`, `[Battleground]`, `[Arena]`, or `[Instance]`.

## 0.1.20

- Friends shows whether a whisper has arrived from each trusted character, with a copyable `/fv trust` line for them to add you.
- Sync status (queue, last outbound whisper, errors) stays visible on the Friends tab and in `/fv status`.

## 0.1.19

- The window closes again: the title drag and tab pages no longer sit over the X, Escape closes even from a text field, and a close handler is wired if the frame template omits one.

## 0.1.18

- Forever Vendetta appears under Options → AddOns, with an open button and minimap toggle.
- The minimap button follows Forever's stock circular map radius so it sits on the ring instead of inside the chrome.

## 0.1.17

- A minimap button opens the blacklist (left-click) and Friends (right-click). Drag it around the minimap. Alerts can hide it. Stock Forever also lists Forever Vendetta in the minimap addon menu.

## 0.1.16

- Alerts sound choices stay inside the window. The list is Classic-era sounds Forever can play: Raid, Ready, Ping, Auction, Level, Tell. Older names such as Drums fall back to Raid.

## 0.1.15

- Alerts lets you pick the warning sound. Raid warning stays the default. The choice is saved with your other alert settings and is not shared.

## 0.1.14

- The window uses metal trim, a rock panel, and character-sheet tabs.
- Blacklist rows, the report header, and the warning show a class icon and a race icon when the client can read them. They are not saved or whispered.

## 0.1.13

- One dark ledger. Quiet controls, burgundy only for the selected tab and for remove or withdraw.
- Friends, blacklist, and alerts each keep their own actions. A single page hides its pager.

## 0.1.12

- One window again. The page is parchment inside the normal frame, with Blacklist, Friends, and Alerts as tabs in the header.
- List and detail share that page, split by a single rule.

## 0.1.11

- Window opens as a two-page Forever spellbook using the game's spellbook panel art.
- Side tabs switch Blacklist, Friends, and Alerts. List and detail sit on facing pages.
- Parchment ink colors replace the flat dark panels.

## 0.1.10

- Blacklist rows are denser, with clearer Mixed chips and author summaries.
- Each friend's report is shown as its own block with a stance-colored edge.
- Stance buttons use stance colors, and a short hint follows the selected stance.
- Warning banner hierarchy is category, title, then detail. Slash command is `/fv` only.

## 0.1.9

- Banner color and label follow the stance. Mixed reports stay neutral and name one author.
- The enemy name box locks while a saved enemy is selected, so a typo cannot create a second report.
- Friend rows say "Last report" and the sync line shows the whisper queue.
- README states the reload queue limit and that chat still prints when sound and banner are off.

## 0.1.8

- UI lives under `UI/Window.lua`. CurseForge upload script and original 400×400 avatar added.
- Security: untrust drops queued whispers immediately; inbound packets re-sanitize every field.

## 0.1.7

- Code laid out under `Core/` (util, identity, store, detect), with `ForeverVendetta.lua` as the entry file.
- Privacy: withdrawn reports no longer keep or resend reasons; chat alerts omit the reason text.
- Author docs moved to `docs/` (`PRIVACY.md`, CurseForge and policy notes).

## 0.1.6

- CurseForge and Blizzard policy packaging: public source notes, clearer license, listing copy, and conduct/privacy wording.
- TOC website link points at the public GitHub repository.

## 0.1.5

- Mixed stances have neutral warnings. Friends show active reports and the last incoming update.
- Saved reports are revealed in the list. Report history has more space, and feedback clears between tabs.

## 0.1.4

- Own repository, separate from ForeverLAN.
- Addon files live at the repository root for CurseForge packaging.

## 0.1.3

- CurseForge package is this folder only: TOC, four Lua files, README, changelog, and license.
- Load tag accepts both Forever and Camelot. The addon still does not connect to the Internet.
- Window code is formatted to match the rest of the addon. Reports, sharing, and alerts are unchanged.

## 0.1.2

- One window with Blacklist, Friends, and Alerts.
- One row per enemy. Each friend's reason stays separate.
- Removing a report or a friend asks for a second click.
