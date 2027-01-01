# Forever Vendetta 0.4.6 — Final report

## Changed

- Field Dossier identity from 0.4.0: stone grounds, bronze hairlines, cream type, one bronze accent.
- 0.4.1 polish: class-coloured names after a visible sighting, tighter name indent when no icons, three-line honesty strip, teaching search placeholder, row hover, compact Delete fit, leftover blacklist copy removed.
- 0.4.2: last-seen stamps skip a rewrite for 15 seconds in the same zone; Friends/Alerts refresh no longer walks nameplates.
- 0.4.3: wider gaps between ledger, profile, Alerts, Overview, banner, and warning-plate buttons.
- 0.4.4: window code split into shared state, ledger, editor, and shell. Hidden list-page resets removed. Friends picker rows stay 28px after refresh.
- 0.4.5: Friends and Alerts refresh in their own files. Ledger search/filter lives with grouping. Unused parchment paint removed.
- 0.4.6: Ledger rows keep Delete off the stance chip. Avenge/Avoid/Watch/Mixed stay readable.
- Ledger: search, filters, sort, compact rows, column labels, list Delete kept.
- Overview: mixed-stance enemies are clickable and stay on the same World or Battlegrounds list.
- Settings `ledgerSort` and `ledgerCompact` default on old SavedVariables.

## Learned

- 0.3 already had a custom shell. Identity and information hierarchy mattered more than another tab rename.
- Reports have `rev`, not a created clock. The profile must not invent timestamps.
- Faces appear only after a visible sighting this session. Class colour follows that same rule.
- A 1,400-line window file was the real structure problem. Tab files should own their refresh as well as their build.
- Public CurseForge is still 0.2.1; this 0.4.x work is local.

## Tested

- Automated Fengari harness: regression tests covering identity, sync, alerts, SavedVariables defaults, sort, compact, list Delete, class colour, honesty lines, migratePlaces, large ledgers, killer-offer UI, sighting throttle, button gaps, and the split window surface.
- Simulated UI construction in the harness (frames, tabs, Escape, themes).
- HTML reconstructions of the Field Dossier screens. These are interface mockups, not in-game captures.

## Uncertain / real Forever client test needed

- In-game spacing, font metrics, scrollbars, and theme paint after `/reload`.
- Compact row Delete hit targets.
- Banner and killer-offer look over the world.
- Alliance and Horde clients.
- Large ledgers near the 200-report bound.

Nothing here was published, committed, or pushed.
