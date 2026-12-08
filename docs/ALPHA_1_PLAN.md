# Lua-Flash Studio — Alpha 1
Status: implementation started from editor 0.20 (CI 47961947844 passed).
Goal: a creator can author a visual novel and call reusable 2D scenes and cinematic animations without needing to program the normal workflow. No genre templates required. Keep Lua/LÖVE and preserve the frozen core-1.0-rc1 branch.

## Implementation sequence
1. Node workspace: a real hierarchy, supported node presets, parent selection, scene root, viewport and inspector. Preserve manifest compatibility; node type is inferred from components rather than inventing an unsupported runtime class. Root-only physics limitation must be visible.
2. Shared animation and game workspace: separate cinematic scene collection from sprite clips and 2D games; design validated, version-compatible storage, scene references, reuse the node tree and inspector.
3. Cinematic timeline: time-based tracks for transforms, visibility, sprite properties; keyframe editing, seeking, playback, interpolation and deterministic runtime. Start with position, rotation and scale; audio/camera/opacity only when backed by working runtime and tested. No MP4 export dependency.
4. VN integration: choose cinematic scene or playable 2D scene from lists; play to completion or open optional activity, return to exact story position; allow reuse of scene compositions. Reuse existing sprite animation support.
5. Communication: explicit completion/result and narrative route selection. Define guarded scene calls from 2D and return behavior; test nested calls, cancellation and invalid references before exposing them.
6. UI polish: context-based properties, readable icons/labels, resource pickers, event authoring, small-window layout, consistent shortcuts. Only show working controls.
7. Stability: save/reopen, undo/redo, rejected invalid edits, project isolation, existing project compatibility, preview cleanup, malformed references; automated Lua 5.1/5.4 and real LÖVE checks. Evaluate low-end PC performance using measurements, not assumed targets.
8. Alpha packaging: Windows launcher, small genre-neutral sample with VN choices, animated cutscene, interactive 2D scene and result-based branch; manual Windows checklist; published version/commit and test status.

## Acceptance gate
- A new project can be made from the UI; create/import a sprite, create a child node, edit transforms, preview and save/reopen.
- Build a cinematic scene with at least two tracks, keyframes and playback; call it from VN and continue.
- Create a 2D interaction using existing controls/events, call it from VN, return a result, choose a route. Scene/node reuse is validated.
- No broken links, no fabricated node types or inaccessible core tools. Existing projects continue opening; frozen RC unchanged.
- CI green, manual Windows workflow verified or explicitly marked pending. Alpha is not a production release.

## Progress
- 0.20: prior focused 2D workspace; CI passed.
- 0.21: step 1 node hierarchy/presets/inspector, tests added. CI 47963061862 passed.

- 0.22: step 2 shared visual scene workspace for cinematics; optional validated cinematic metadata in main, old projects supported. Sprite clips stay separate; cinematic scenes exclude game logic/physics/maps. Static preview only; no timed playback or VN cinematic call yet. CI 47963387949 passed.

- 0.23: first transform timeline (step 3): bounded per-node keys, linear/step sampling, duration and time, dock with property rows, key insertion/removal, standalone playback and preview. Sprite clip timing, audio/camera/opacity tracks, nested cinematic playback and VN calls remain pending. CI 47963817141 passed.

- 0.24: step 4 sequential and optional cinematic calls using independent scene host; automatic completion at duration without writing story variables. Existing gameplay calls remain supported. No arbitrary node embedding in VN or nested cinematic timelines yet; game-to-story call/return remains step 5. CI pending.

- 0.25: step 5 initial game-to-narrative call/return via call_story action, isolated story session, suspended game state, optional scalar result mapping, cancellation, depth guard and returned/cancelled/failed events. No audio backend for called story yet, no checkpoint for suspended game, no arbitrary VN node embedding. CI pending; 0.24 CI 47964154309 passed.

- 0.26: step 6 initial polish: categorized inspector, visual node/resource selectors, event/action/condition pickers, type-colored tree markers, clipped labels and central timeline dock. Corrected 0.25 regression test expectation: triggering frame completes before suspension; test must measure from call opening, not preceding frame. CI 0.25 failed at tests/editor_story_call_test.lua:26; 0.26 CI 47965231430 passed. No claim of manual Windows verification.

- 0.27: step 7 started with manifest write read-back, verified backup rotation and preservation of valid backup after a corrupt primary. Added fault-injection regression tests for short writes, backup verification and unreadable primary. Still single-process, non-atomic storage; manual Windows recovery/validation and full Alpha sample remain pending. CI 47965618037 passed.

- 0.28: step 7 end-to-end regression through editor commands and controller: validated save/reopen, rejected edits, undo/redo, two-track cinematic, reusable composition, both minigame results and skip route, preview save/load and isolation, cleanup. Headless graphics stub; existing real LÖVE smoke remains in CI. Not the distributable Alpha sample; manual Windows and packaging remain pending. CI 47967473174 passed.

- 0.29: step 8 started with playable Estação de sinal sample, bundled original PNG, declarative HUD/input and result branches, editable local copy with no overwrite, CLI and Windows batch arguments, installer and real LÖVE smoke tests. CI 47967739279 failed in real LÖVE graphics smoke: assets directory omitted from temporary test directory; Lua and physics checks passed. Windows manual checklist and final release gate pending. A failed partial install may require manual recovery; no automatic deletion.

- 0.30: fixed graphics test asset staging; real LÖVE editor smoke now opens the installed sample and preflights its PNG. Added reproducible source packages (.love and Windows ZIP), explicit Windows shortcuts, and manual checklist. CI builds and uploads packages only after tests pass. No bundled LÖVE executable, release/tag or manual Windows approval; CI pending.

- 0.31: added bounded packaged-application diagnostic for cinematic timing, mouse HUD controls, win/lose/skip routes and cleanup, with no project or save writes. CI runs both the actual .love and extracted Windows ZIP and verifies SHA-256 checksums before upload. 0.30 CI still running at preparation time (47968482351); 0.31 CI pending. Windows manual gate remains pending.
