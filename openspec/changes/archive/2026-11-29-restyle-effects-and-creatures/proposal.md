# Proposal: Effects and creatures on the palette, Remastered 1996 (M5)

Milestone: visual style, Remastered 1996 (docs/visual-style, plan 06, M5). Style rules FX-1, PAL-1, PAL-2, CHR-4.

## Why

The particle and insect sprites (flame, smoke, motes, rain, snow, bees, mosquitoes, fireflies, butterflies) were drawn in free RGB colours. The motes used four purples outside the palette. One ordinary creature, the hare, wore almost exactly the earth mana colour (0.03 apart). The meaning colours are the eight mana colours: they say which magic is about, and scenery and ordinary creatures should not borrow them.

## What Changes

- Every shown texel of every generated sprite (alpha of a half or more: sprites are alpha-tested) is a base-palette colour.
- Ordinary creatures keep at least 0.1 (in RGB) from each of the eight mana colours. The hare becomes grey-brown. Magical creatures keep their mana's colour on purpose.

## Impact

`tools/gen/gen_sprites.py` (sprites regenerated), `data/creatures.lua` (the hare's colour), tests.
