# Visual coverage and acceptance reference

Use this matrix during discovery, style specification, gap analysis and final verification. For each category record applicable elements, source paths, style rules, test scenes, evidence and verdict. Mark N/A only with rationale.

| Category | Required coverage |
|---|---|
| Rendering | Render pipeline, shaders, materials, texture sampling, resolution, anti-aliasing, outlines, fog, color grading, post-processing, reflections |
| Geometry | Meshes, sprites, voxels, proportions, silhouettes, topology, LOD, visual versus collision geometry |
| World | All biomes, terrain, vegetation, water, sky, weather, day/night, procedural generation, transitions, distant scenery |
| Architecture | Buildings, interiors, exteriors, doors, windows, construction pieces, modular kits, landmarks |
| Characters | Player, NPCs, enemies, creatures, faces, clothing, equipment, customization, portraits, first-person hands |
| Objects | Weapons, tools, resources, pickups, furniture, vehicles, interactables, crafting/building assets |
| Lighting | Ambient, direct, indirect, shadows, emissive materials, local lights, interior/exterior transitions |
| Motion | Locomotion, combat, interaction, idle, facial animation, camera motion, transitions, animation timing |
| Effects | Particles, magic, combat feedback, damage, healing, environmental effects, decals, trails |
| Camera | Perspective, framing, FOV, zoom, clipping, cutscenes, screen shake, VR comfort where applicable |
| Interface | HUD, menus, inventory, maps, dialogue, tooltips, icons, typography, cursors, loading, pause, settings, error states, touch UI |
| Readability | Threat recognition, faction distinction, interactable affordances, contrast, text legibility, color-independent cues, accessibility settings |
| Pipeline | Asset formats, import settings, naming, atlas packing, compression, procedural seeds, attribution, build packaging |
| Platforms | Each supported renderer/device, aspect ratios, resolutions, input modes, quality tiers, fallback paths |

## Visual contract template
Assign stable rule IDs. For each rule specify category, requirement, measurable parameter or reference, allowed variation, prohibited treatment, rationale and verification method. Define palette roles rather than forcing every object into the same colors. Establish hard limits from documented budgets or measured prototypes; do not invent universal numeric targets.

## Reference scene coverage
Include representative normal gameplay in every biome or major environment family; interiors and exteriors; day/night and weather states where present; character close-ups and normal gameplay distance; combat and noncombat interaction; dense scenes; procedural samples; all major UI screens; loading and error states; supported aspect ratios and quality tiers. Choose additional edge cases from the actual game. Use fixed seeds and camera positions where practical. Record sampling limits rather than claiming exhaustive coverage of infinite procedural worlds.

## Rubric
Score each applicable category 0–3 with evidence: 0 absent/broken, 1 materially inconsistent, 2 compliant with minor polish issues, 3 fully conforms to the guide in inspected samples. Scores are diagnostic, not a substitute for hard gates. Every applicable category must reach at least 2, every mandatory rule must pass, and no critical or major defect may remain. User may require stricter criteria. Untested is not a pass.

- Critical: crashes, lost content, broken gameplay, inaccessible essential interaction, unsupported mandatory platform, licensing violation.
- Major: clear art-direction mismatch, missing asset family, inconsistent core UI, significant readability or performance regression, violated mandatory rule.
- Minor: localized cosmetic defect that does not violate a mandatory rule or impair gameplay.

For each audit entry record rule ID, scene/asset ID, platform, capture path, observed result, score, severity, verdict (pass/fail/blocked/N/A), fix task and retest evidence. Human approval is required for unresolved subjective decisions; do not fabricate a review.
