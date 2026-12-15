# 🏗️ Issue #46: Audit and Standardize Code Structure

Issue: https://github.com/AzeOcram/checkpoint-gamejam/issues/46
Branch: `refactor/architecture-audit` (from `origin/main` @ `349a3d3`)

**Goal:** behavior-preserving cleanup. No gameplay, balancing, UI, QTE difficulty, reward, penalty or timing changes unless approved.

**Legend:** ✅ done · 🔄 in progress · ⏳ not started · ⚠️ blocked · 📝 documented only (not changed)

## 📊 Progress

| # | Stage | Status |
|---|-------|--------|
| 1 | Setup and baseline | ✅ Done |
| 2 | Audit (read-only) | ⏳ Not started |
| 3 | Regression tests first | ⏳ Not started |
| 4 | Resource ownership | ⏳ Not started |
| 5 | Clarify Player's responsibility | ⏳ Not started |
| 6 | QTE lifecycle (minimal) | ⏳ Not started |
| 7 | Data ownership, naming and typing | ⏳ Not started |
| 8 | Verify, review and PR | ⏳ Not started |

## ✅ Decisions made

- 🩸 Friend crisis HP write: **preserve behavior** (no game over from a crisis). Document it, do not fix it.
- ⚡ `EnergySystem.add()` refreshes the Energy label, and the event-QTE reward goes through it (same `int()` amount).
- 📦 One branch, one PR. One commit per file, no Claude signatures in commits or the PR.
- 🎯 QTE scope: minimal. Only `SlicePaperQTE`'s duplicated timer/lifecycle code.
- ⏱️ `Player.play_time` tick stays in Player (moving it changes when time advances). Documented as a recommendation.

---

## 1. ✅ Setup and baseline

- [x] Fetched `origin`; local `main` was stale (`727fc87`), fast-forwarded to `origin/main` (`349a3d3`)
- [x] Created `refactor/architecture-audit` from `origin/main`
- [x] Stashed and restored the Godot-editor noise in the working tree (`stash@{0}` still holds the original `project.godot` edit)
- [x] Baseline via Godot MCP: editor connected, 0 errors, 9 scripts to be touched validate clean
- [x] `plan.md` created

⚠️ **Headless tests not run yet.** `tests/test_*.gd` hang before `quit()` because the Dialogue Manager addon assets are not imported in `.godot/` after the branch switch (`DialogueResource` / `.dialogue` fail to load). Needs an editor re-import. Until then, stage 3 and 8 run through the MCP editor instead. Do not run the loop without a time cap.

Skills: `run`, `pstack:principle-prove-it-works`, `pstack:principle-sequence-verifiable-units`

## 2. ⏳ Audit (read-only)

- [ ] Re-read the touched files on the new base (they changed since the first read)
- [ ] Sweep `scripts/`, `scenes/`, `resources/`, `tests/`
- [ ] Group findings: correctness risk, maintainability, duplication, naming/style
- [ ] Mark each: safe refactor / needs approval / document only
- [ ] Blast-radius check on `Player.*`, signals, node paths

Skills: `ponytail:ponytail-audit`, `pstack:how`, `pstack:blast-radius`, `pstack:thermo-nuclear-code-quality-review`, `mattpocock-skills:codebase-design`, `mattpocock-skills:domain-modeling`, `pstack:principle-minimize-reader-load`

## 3. ⏳ Regression tests first

- [ ] `tests/test_resource_ownership.gd`: Energy `add()` refreshes the label, event reward credits `int(lerp(20, 50, progress))`, friend Luck reward clamps at `MAX_LUCK` and emits `luck_changed` once
- [ ] `tests/test_game_over.gd`: HP 0 emits `game_over` and reaches the game-over scene
- [ ] `tests/test_qte_lifecycle.gd`: `SlicePaperQTE` timeout gives `FAILURE` after the feedback delay
- [ ] Note which fail before the fix and which are pure characterization

Skills: `mattpocock-skills:tdd`, `pstack:tdd`, `pstack:principle-test-behavior-not-implementation`

## 4. ⏳ Resource ownership

- [ ] `energy_system.gd`: `add()` calls `update_energy_ui()`, drop the duplicate refresh in `_on_tapped`
- [ ] `event_qte_system.gd`: reward through `EnergySystem.add(int(reward))`
- [ ] `player.gd`: `upgrade_luck()` emits `luck_changed`, remove the external emit in `stats_system.gd` (no double emit)
- [ ] `friend_qte_manager.gd`: Luck reward via `Player.upgrade_luck()`, no hardcoded `0.9`
- [ ] 📝 Crisis `Player.hp` write stays, with a short comment and a PR note

Skills: `pstack:principle-boundary-discipline`, `pstack:principle-fix-root-causes`, `pstack:principle-migrate-callers-then-delete-legacy-apis`, `pstack:principle-laziness-protocol`, `ponytail:ponytail`

## 5. ⏳ Clarify Player's responsibility

- [ ] `main.gd` connects `Player.game_over` and changes to `game_over.tscn`
- [ ] Remove `Player._handle_game_over()` (only caller is `take_damage`)
- [ ] 📝 `play_time` tick stays in Player, documented with a recommendation

Skills: `pstack:principle-foundational-thinking`, `pstack:principle-model-the-domain`, `mattpocock-skills:codebase-design`, `pstack:blast-radius`

## 6. ⏳ QTE lifecycle (minimal)

- [ ] `slice_qte.gd`: drop duplicated `_process`/`_ready`, use `BaseQTE._process` and `_update_qte`
- [ ] Override `_on_timeout` so the label still shows `0.0` before the failure
- [ ] Keep Slice's own `_finish` (sound, sprites, 2s delay), add a one-line comment on why
- [ ] Confirm `FriendQTE` / `FriendRecruitmentQTE` split is already right (expected: no change)

Skills: `pstack:principle-subtract-before-you-add`, `pstack:principle-redesign-from-first-principles`, `mattpocock-skills:codebase-design`

## 7. ⏳ Data ownership, naming and typing

- [ ] Comment in `stats_system.gd`: `shop_luck` vs `Player.luck` vs `get_value("luck")`
- [ ] Safe type annotations (e.g. `energy_system: EnergySystem`)
- [ ] Name only magic numbers that are duplicated
- [ ] 📝 File/class name mismatches (`friend.gd` / `FriendNode`, `num_formatter.gd` / `NumberFormatter`, `slice_qte.gd` / `SlicePaperQTE`), `print` diagnostics, and `get_luck_chance` vs `roll_luck_skip` stay as audit recommendations

Skills: `pstack:principle-type-system-discipline`, `mattpocock-skills:domain-modeling`, `pstack:technical-writing`, `pstack:deslop`, `pstack:no-comments`

## 8. ⏳ Verify, review and PR

- [ ] Run all tests, `validate_scripts`, `get_errors`
- [ ] Manual loop via Godot MCP: tap/Energy, upgrades, Social Battery, friend select/recruit, friend + event QTEs (incl. Luck skip), pause/resume, game over and win
- [ ] `code-review`, `simplify`, `pstack:thermos`, fix real findings
- [ ] PR with audit list, behavior notes, documented-only items (no push without approval)

Skills: `pstack:principle-prove-it-works`, `code-review`, `simplify`, `pstack:thermos`, `pstack:make-pr-easy-to-review`, `mattpocock-skills:pr`
