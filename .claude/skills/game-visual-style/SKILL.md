---
name: game-visual-style
description: Propose five game-wide art directions, obtain a selection, specify and plan a complete visual transformation, implement it, and verify rendered visual conformance and gameplay compatibility. Use for game restyling, art direction, graphics overhauls, and visual consistency audits.
---

# Game Visual Style Transformation

## Mission
Transform an existing game into a coherent, selected visual style while preserving its functional identity. Treat specifications as requirements, not suggestions. Do not claim visual success without rendered evidence. Read `references/visual-audit.md` for the mandatory coverage matrix and acceptance rubric.

## Operating rules
- Work in the current repository; inspect repository instructions and version-control status first. Preserve unrelated changes. Never discard user work.
- Discover actual tools, engine, rendering pipeline, asset formats, target platforms, licenses, tests and build commands. Do not assume a particular engine or image-generation capability.
- Maintain a traceable record of requirements, decisions, changes, evidence and unresolved issues. Use repository conventions for generated documents; otherwise use `docs/visual-style/`.
- Preserve gameplay rules, collision geometry, navigation, interaction semantics, accessibility, controls, saves, narrative and content unless the user explicitly approves changes. Distinguish visual geometry from physical geometry.
- Do not silently reduce platform support, performance targets or accessibility. Do not use unlicensed assets or imitate a named artist as a substitute for a concrete design specification.
- If a necessary capability is unavailable, report it, use an approved alternative if possible, and mark affected verification as blocked. Never fabricate screenshots, tests or assets.

## Phase 1 — Discover and establish baseline
1. Locate OpenSpec configuration, canonical specs, active changes, design documents and repository instructions. Read relevant specifications in full, including scenarios and constraints. If OpenSpec is absent, use game design documents, README, art briefs and other authoritative project documentation. If documentation is incomplete, inspect implementation and label inferred requirements; ask about material conflicts.
2. Inventory scenes, levels, biomes, entities, UI states, assets, shaders, rendering systems, cameras, animation, VFX, accessibility modes and platform-specific paths. Record paths and dependencies. Include generated and procedural content.
3. Build and run the baseline where possible. Capture representative screenshots and record test results, resolution, hardware/platform, frame times, memory, draw calls and loading metrics where available. Record existing failures separately.
4. Write `01-discovery.md`: source references, gameplay invariants, visual inventory, baseline evidence, constraints, uncertainties and gaps.

## Phase 2 — Propose exactly five art directions
Create five materially distinct, game-appropriate styles, not palette variants. Respect mandatory existing visual requirements; if a proposal conflicts, identify the required specification amendment and do not present it as compliant. For each provide:
- Name, one-sentence visual thesis, player experience, mood and design pillars.
- Shape language, proportions, silhouette, palette with representative hex values, materials, texture treatment, lighting, shadows, camera and post-processing.
- Treatment of characters, environments, props, UI, typography, animation and effects.
- Examples for the same representative gameplay scene, interior, character and UI screen so comparisons are meaningful. Generate concept references only if appropriate tools are available; otherwise supply precise text briefs. Label mockups as concepts, not game captures.
- Technical approach, asset pipeline, target-platform feasibility, readability/accessibility, performance implications, production cost (relative), risks and tradeoffs.
- Compatibility verdict: feasible, conditional or incompatible, with reasons and evidence. Do not guarantee feasibility without evidence.
Write `02-style-options.md` and present a comparative matrix and recommendation. **Stop and wait for explicit selection** unless the user has already unambiguously selected one of these directions. Do not modify game implementation before selection.

## Phase 3 — Freeze the visual contract
Translate the selected direction into `03-style-guide.md`. Define measurable rules, permitted ranges, examples, exceptions and anti-patterns. Cover all applicable rows in the reference matrix. Establish design tokens and shared asset conventions, including scale, palette roles, texture resolution/filtering, geometry budgets, material parameters, lighting, typography, UI spacing, animation timing and effect limits as appropriate. Define intentional variation by biome, faction, time of day and gameplay state without breaking the shared style. Define reference scenes and acceptance criteria. Separate hard requirements from preferences. Record approval and version of the guide.

## Phase 4 — Compatibility gate and gap analysis
Compare the visual contract with the canonical requirements, implementation, engine capabilities, platform budgets, gameplay readability, accessibility, asset licensing and build pipeline. Prototype risky techniques in isolation where permitted. Document findings in `04-compatibility.md`, including severity, evidence, mitigation and remaining risk. Stop for approval if a conflict requires changing gameplay, mandatory specs, supported platforms or other hard constraints. Do not implement an incompatible direction silently.
Create `05-gap-analysis.md` with one row per affected asset, asset family, scene, component or system. Include ID, current state, target state, exact paths, change type (retain/modify/replace/create/remove), dependencies, implementation method, verification and status. Mark unaffected and not-applicable categories with rationale. Expand families into concrete inventories or deterministic generation rules; no unbounded 'update remaining assets' tasks.

## Phase 5 — Executable implementation plan
Write `06-implementation-plan.md` with ordered milestones and a dependency graph. For each task specify ID, requirement/style rule IDs, files or discovery procedure, concrete edits, asset inputs/outputs and licensing, dependencies, estimated effort, risk, acceptance criteria, test commands, visual evidence required and rollback strategy. Include asset generation/import, integration, cleanup, platform builds and regression tests. Plan shared rendering and design tokens first, then a vertical slice, then full coverage and polish. Define milestone gates and stop conditions.
If OpenSpec exists, follow the repository's actual OpenSpec workflow: create a change proposal, design, tasks and spec deltas as appropriate; validate using installed tooling and keep canonical specs intact until the prescribed merge/archive step. Map every task to requirements and scenarios. Otherwise use the repository's planning convention. Avoid duplicate conflicting sources of truth.
If the user requested planning only, stop here. If implementation is authorized, proceed. When scope is unclear, ask before making implementation changes.

## Phase 6 — Execute incrementally
1. Implement shared tokens, material/shader foundations, asset pipeline and reusable UI components.
2. Transform a representative vertical slice containing environment, character, UI and effects. Run tests and capture actual screenshots. Compare against the style guide. Seek approval if material art-direction decisions remain unresolved.
3. Execute remaining tasks in dependency order. Reuse shared systems rather than per-scene overrides. Preserve identifiers and serialization compatibility where required. Use reproducible asset-generation scripts and seeds when applicable. Do not replace required game content with placeholders.
4. At each milestone build, run relevant tests, inspect rendered output, update task status and record evidence. Keep baseline and after captures comparable. Recheck performance and gameplay invariants. Fix regressions before proceeding or explicitly document blockers.
5. Remove obsolete assets only after checking references, runtime loading and migration implications. Maintain attribution and license records.

## Phase 7 — Verify and correct
Write `07-verification.md`. Audit every applicable category and representative gameplay state using the reference rubric. Use actual screenshots or video frames from the running game, not generated concept images. Include deterministic camera positions, seeds, time, resolution and platform where possible. Inspect image evidence directly if vision is available; otherwise request human visual review and mark the visual gate pending. Automated image comparisons may detect regressions but cannot alone establish artistic coherence.
Run existing unit, integration, gameplay and build tests; add targeted tests for changed behavior, asset integrity, shader compilation, layout and visual regressions where feasible. Check target-platform compatibility and compare measured performance to baseline and documented budgets. Distinguish tested platforms from untested ones.
For each finding record severity, evidence, violated rule, corrective task and retest result. Iterate until all mandatory criteria pass or a blocker requires user action. Never weaken criteria to obtain a pass. Re-audit affected and dependent scenes after fixes.

## Phase 8 — Final acceptance
Deliver a concise summary with selected style, implemented changes, before/after evidence paths, requirement-to-task traceability, test and performance results, platform coverage, remaining limitations and reproduction instructions. Update OpenSpec status using repository conventions only after requirements are satisfied. A completed transformation requires all mandatory tasks complete, no unresolved critical/major visual or functional issues, verified gameplay invariants, and visual evidence across the required coverage. Subjective artistic approval remains with the user. If any gate is blocked, report partial completion rather than claiming success.
