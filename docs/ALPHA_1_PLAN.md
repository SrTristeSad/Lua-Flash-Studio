# Lua-Flash Studio — Alpha 1
Status: Alpha 1 test candidate consolidated at editor 0.31; automated gate passed (CI 47968606455). Windows manual verification pending. Frozen-by-convention branch alpha-1 points to 86a150d7f75687f57c57d39d601ad755dd83af93.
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

- 0.30: fixed graphics test asset staging; real LÖVE editor smoke now opens the installed sample and preflights its PNG. Added reproducible source packages (.love and Windows ZIP), explicit Windows shortcuts, and manual checklist. CI builds and uploads packages only after tests pass. No bundled LÖVE executable, release/tag or manual Windows approval; CI 47968482351 passed.

- 0.31: added bounded packaged-application diagnostic for cinematic timing, mouse HUD controls, win/lose/skip routes and cleanup, with no project or save writes. CI runs both the actual .love and extracted Windows ZIP and verifies SHA-256 checksums before upload. CI 47968606455 passed, including packaging, packaged application checks and upload. Windows manual gate remains pending.

## Candidate handoff
- Baseline branch: alpha-1, exact commit 86a150d7f75687f57c57d39d601ad755dd83af93. Branch is preserved by convention, not a protected ref or tag.
- Core RC1 remains at 6b3c70ac9886b15ea9b0fd151a596bc75d1ea5cf.
- Artifact: lua-flash-studio-alpha-0.31 (16125604390), available on the successful CI run. Includes Windows source ZIP, .love and SHA256SUMS.txt; expiration 2027-03-08. No standalone Windows executable.
- Manual Windows checklist and low-end hardware measurements pending; no claim of production readiness, full visual authoring coverage or public release. Do not move the tested baseline for routine development.
- Next work should prioritize creator-reported defects and remaining visual authoring gaps, especially HUD and reusable game-scene workflows, rather than expand core scope without a decision.

## Post-candidate UI reconstruction (0.32)
Creator reported that the interface did not match prior decisions. Restore simple Kocho-inspired VN and Godot-inspired animation/game 2D workspaces, with reusable scenes. Separate project navigation and dedicated workspaces; compact chrome. Alpha 1 and Core RC1 preserved. Automated and creator visual acceptance pending. CI alone cannot certify design.

- 0.33: creator confirmed the intended application-like flow: projects, single History list, bottom New scene/New animation/New minigame, focused narrative editor with no permanent sidebar; separate Godot-style 2D and cinematic workspaces. Removed the 0.32 category rail and narrative sidebar; advanced story options are full-page, contextual. CI 0.32 passed (48194311104), 0.33 pending. Automated screenshots are evidence for visual review, not creator approval.

- 0.34: preserve approved 0.33 layout, fix project-first startup, history list position and scroll bounds, disable global actions during contextual pickers, and exercise actual project/story/scene row clicks in layout capture tests. 0.33 CI 48199116767 passed; screenshots artifact 16236086166. 0.34 CI pending. Core and Alpha 1 unchanged.

- 0.35: preserve confirmed screen flow; simplify narrative authoring with clickable dialogue, single two-choice creation form, contextual text and destination editing preserving option metadata, transactional cancellation/undo checks, three additional captures. 0.34 CI 48200413302 passed; 0.35 pending. No runtime or Alpha 1 change.

## VN-first development (0.36)
Creator paused independent animation and minigame work and requested professional UI. Default authoring hides extension creation; legacy tools are opt-in via project menu, preserving runtime, project data and Alpha 1. First reusable editor UI primitives introduced, not a completed toolkit. 0.35 CI failed at real editor smoke choice text assertion (48206042154); replace field edit with validated patchChoice transaction, improve diagnostics. 0.36 CI pending.

- 0.37: reusable geometric line icons, icon buttons and navigational cues. Fix single-line input pattern (literal escaped backslashes matched letters r/n rather than CR/LF); add direct regression assertions. 0.36 CI 48216092401 failed at choice text; 0.37 pending. No new minigame/animation features.
