# Forever Vendetta — Product audit (local 0.4.6)

Audited against the local repository, not the public CurseForge page. Public CurseForge still lists **0.2.1**. Local addon after this cleanup is **0.4.6**.

## What the product actually is

Friends-only PvP intelligence for WoW Forever (Interface 16001). Local SavedVariables, FVendetta1 whispers, Avenge / Avoid / Watch, World vs Battlegrounds, visible-unit warnings. No Internet, radar, stealth reveal, or automated combat.

Load order: Util → Identity → Store → Social → Scores → Detect → Tips → Plates → Comms → Widgets → Themes → Banner → Friends → Alerts → Overview → State → Ledger → Editor → Window → Minimap → Options → ForeverVendetta.lua.

## Architecture that should stay

| System | Why it stays |
|---|---|
| `ForeverVendettaDB.realms[realm]` | Account-wide, realm-split storage |
| Independent reports per owner + place | Author attribution is the product |
| Tombstones + revision merge | Sync cannot revive withdrawn rows |
| First Last identity | Forever names are two-part |
| FVendetta1 + optional gold trailing packet | Existing friends must keep receiving |
| Sightings / scores / pins / ignored | Local only; never whispered |
| Detect: nameplate, target, focus, mouseover | Visible-unit only |
| Theme tokens mutated in place | Existing theme setting persists |

## UX after 0.4 / 0.4.1

- Field Dossier replaced the ember console: stone grounds, bronze hairlines, cream type, one bronze accent.
- Overview lists recently seen enemies with zone, mixed-stance rows you can open, last warning this session, last attacker, and sync health.
- Ledger search, filters, sort, and compact rows are in. List Delete remains.
- Profile honesty is three coloured lines: Logged, Opinion, Guessed.
- Class colour paints the enemy name only after a visible sighting this session.
- Friends still tell the truth (`No reply yet` / `Sharing works`).
- Alerts remains a settings sheet. Session last-alert can be shown; a permanent alert archive would be new data.
- CurseForge gallery still shows 0.2.1.

## Architecture notes from the Lua audit

- Wire stays `FVendetta1`, WHISPER only, sender is author, 255-byte cap, optional trailing place and gold.
- Window frames are built once, then shown/hidden. `A.refresh` rebuilds the visible surface and does not rewrite an unsaved draft.
- Default landing tab remains World. Overview is not the default.
- `repairStore` still remaps reports more thoroughly than scores/sightings/pins. Do not wipe SavedVariables to clean a list.
- Whisper queue is session memory only.

## Technical debt

- Window presentation is split: `UI/State.lua` shared ctx, `UI/Ledger.lua` list grouping and filters, `UI/Editor.lua` profile/edit, `UI/Friends.lua` / `UI/Alerts.lua` tab refresh, `UI/Window.lua` shell. Do not invent a framework.
- Hidden pagination widgets remain after the scroll list replaced pages. Harmless; tests assert they stay hidden.
- Theme GOLD is used as both heading color and action accent, so identity and stance colors compete if GOLD is also Avenge.
- Reports store `rev`, not a wall-clock created time. The profile must not invent report timestamps.
- Faces (class/race) are session-only and only after a visible sighting. The UI must hide icons until then.
- Tests lock layout contracts: window 960×620, left rail, Avoid width 104, Camped chip 76, history title y 328, sound checkbox y 28, captions Overview/World/Battlegrounds/Friends/Alerts, “World PvP”, “Trusted friends”, “VENDETTA”.
- Sighting stamps now skip a rewrite when the same enemy stays visible in the same zone for under 15 seconds.
- Face scanning on refresh now runs for Overview and the ledgers, not Friends or Alerts.

## Compatibility

- Interface 16001, AllowLoadGameType forever/camelot.
- Secret/inaccessible APIs skipped via `A.plain` / `A.flag` / `A.call`.
- Missing APIs must not crash. Probe remains `/fv probe`.
- No new wire fields. No SV wipe. New settings keys must default safely.

## Do not rewrite

Store merge, Comms queue, Detect matching, Scores settlement, Identity First Last, and SavedVariables schema. Change presentation, information hierarchy, and local UX only.
