# Forever Vendetta 0.4.1 — Field Dossier specification

Chosen concept: **C — Field Dossier**.

## Identity

A friends-only PvP intelligence window that feels like a Warcraft dossier, not a website. Custom chrome. No stock `BasicFrameTemplate`. No copied addon art.

## Window

- Size stays **960×620** so the existing scale-to-fit and tests remain valid.
- Left rail **168** px. Wordmark **VENDETTA**. Hint: Friends-only PvP.
- Nav order: Overview, World, Battlegrounds, Friends, Alerts.
- Close control remains a custom **X**.
- Footer: feedback left, place / friends / queue right, version far right.

## Colours (Dusk / Field default)

| Token | Role |
|---|---|
| DUSK `.055,.050,.044` | Window wash |
| RAIL `.038,.034,.030` | Nav rail |
| PAGE_VEIL `.102,.094,.082` | Panels |
| FIELD `.028,.025,.022` | Inputs |
| ROW / ROW_ON | Ledger rows / selection |
| GOLD / HEAD bronze `.78,.64,.38` | Headings, selection, primary actions |
| INK cream `.94,.91,.84` | Body |
| Avenge rust, Avoid amber, Watch slate | Stance only |
| LOGGED / OPINION / GUESSED | Honesty strip |

Themes (Dusk, Parchment, Alliance, Horde, Night, Ember) keep the same roles with their own grounds. Stance colors do not theme-shift.

## Typography

- Heading / enemy name: `GameFontNormalLarge` or `GameFontNormal`
- Body: `GameFontHighlight`
- Metadata: `GameFontHighlightSmall`
- No custom font files

## Ledger

- Search names, authors, reasons
- Filters: All, Avenge, Avoid, Watch, Muted, Pinned, Seen
- Sort: last seen (default, pinned first), name, stance
- Compact rows optional; default remains the readable dossier row
- Mixed stances labelled Mixed
- Delete only your report, two-click confirm
- Empty states tell the player the next real action

## Profile

- Read first, then edit
- Fact strip: Logged last seen, Opinion mixed/agreed, Guessed local D/K
- Each report keeps author, stance, reason, optional gold
- No invented report timestamps (`rev` is not a clock)
- Class/race icons only after a visible sighting this session
- Known class colours the enemy name. Unknown class stays cream.
- Honesty is three lines: Logged, Opinion, Guessed

## Overview

Attention board: recently seen, mixed enemies as clickable rows, last session alert if one fired, sync health. No fake metrics.

## Friends

Trusted names, sharing status, report count, last heard when known, queued whispers. Mutual trust copy stays. No “online now” claim.

## Alerts

Existing settings only. Session last-alert line if available. Preview alert. Themes.

## Banner

Same 720×104 cinematic plate, restyled to Field tokens. World clicks pass through.

## Compatibility

Preserve FVendetta1, SavedVariables keys, First Last, World/BG split, alerts, trust. New settings `ledgerSort` and `ledgerCompact` default safely.
