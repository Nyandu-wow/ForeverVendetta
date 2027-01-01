# Forever Vendetta — Interface concepts

Research inputs: Smooth Map (ambition, not appearance), Baganator, BetterBags, Auctionator, Leatrix Plus, Plater, Details!, WeakAuras, AdiBags, ElvUI/Tukui, plus Forever classic-look UIs (EraUI, DefaultUI++). Classic 1.12 language: stone panels, hairline frames, GameFont hierarchy, tooltip honesty, restrained gold.

Vendetta must not resemble Smooth Map, ElvUI, or a web dashboard.

## Concept A — Archive Ledger

**Visual direction.** Dark archive of written grudges. Parchment-ink grounds, serif emphasis, antique gold.

**Palette.** Brown-black `#16110c`, panel `#22180f`, cream `#f0e4c8`, gold `#c9a45a`.

**Typography.** Serif names, muted metadata.

**Composition.** Same left rail, ledger + dossier.

**Strengths.** Warcraft atmosphere. Readable names.

**Weaknesses.** Too close to the existing Parchment theme and to 0.1. Gold-on-brown reads as stock Classic chrome. Weak modern density.

## Concept B — Command Deck

**Visual direction.** Military PvP operations room. Status strip, steel-blue accent, dense table.

**Palette.** Charcoal-navy, steel `#7aa0d4`, stance colors for Avenge/Avoid/Watch.

**Typography.** UI sans, small table type.

**Composition.** Top status strip, compact columns.

**Strengths.** Scan speed. Clear operational state.

**Weaknesses.** Generic ops dashboard. Weak Warcraft identity. Steel-blue competes with Watch.

## Concept C — Field Dossier (chosen)

**Visual direction.** A field intelligence dossier for friends. Cool dark stone, bronze hairlines, cream type, one bronze accent for selection and primary actions. Stance colors stay Avenge / Avoid / Watch.

**Palette.** Stone `#0e0d0c`, panel `#191714`, cream `#f0e8d6`, bronze `#c6a35a`. Avenge rust, Avoid amber, Watch slate. Logged cool, Opinion bronze, Guessed sand.

**Typography.** GameFontNormalLarge for names and headings; GameFontHighlightSmall for metadata. No bundled custom fonts.

**Composition.** Left rail remains. Content mast: heading, count, Add enemy / Add target. Ledger has column labels. Profile opens as a dossier with a Logged / Opinion / Guessed strip, then independent report cards.

**Strengths.** Unmistakably Warcraft without copying Classic frames. Modern ledger usability. Honesty stays visible. Distinct from 0.3 ember console.

**Weaknesses.** Bronze can drift toward gold decoration if overused. Density must stay controlled.

## Why C

A is atmosphere without a new product. B is usability without Warcraft. C combines classic panel craft with a modern dossier/ledger workflow, and it can ship without changing FVendetta1, SavedVariables, or detection.

Mockups: `docs/concepts/a-archive.html`, `b-command.html`, `c-dossier.html`.
