# 🏗️ Issue #46: Audit and Standardize Code Structure

Issue: https://github.com/AzeOcram/checkpoint-gamejam/issues/46
Branch: `refactor/architecture-audit` (from `origin/main` @ `349a3d3`)

**Goal:** behavior-preserving cleanup. No gameplay, balancing, UI, QTE difficulty, reward, penalty or timing changes unless approved.

**Legend:** ✅ done · 🔄 in progress · ⏳ not started · ⚠️ blocked · 📝 documented only (not changed)

## 📊 Progress

| # | Stage | Status |
|---|-------|--------|
| 1 | Setup and baseline | ✅ Done |
| 2 | Audit (read-only) | ✅ Done |
| 3 | Regression tests first | ✅ Done |
| 4 | Resource ownership | ✅ Done |
| 5 | Clarify Player's responsibility | ✅ Done |
| 6 | QTE lifecycle (minimal) | ✅ Done |
| 7 | Data ownership, naming and typing | ✅ Done (safe items only) |
| 8 | Verify, review and PR | 🔄 Verified and reviewed; PR drafted, not pushed |

## ✅ Decisions made

- 🩸 Friend crisis damage uses `Player.take_damage(1)`: reaching 0 HP triggers Game Over.
- ⚡ `EnergySystem.add()` refreshes the Energy label, and the event-QTE reward goes through it (same `int()` amount).
- 📦 One branch, one PR. One commit per file, no Claude signatures in commits or the PR.
- 🎯 QTE scope: minimal. Only `SlicePaperQTE`'s duplicated timer/lifecycle code.
- ⏱️ `Player.play_time` tick stays in Player (moving it changes when time advances). Documented as a recommendation.
- 🤝 Approved: hangouts that reach maximum connection grant the one-time Luck reward.
- 🔁 Approved: Retry restores each friend's authored QTE timer range.
- 🍀 Approved: remove obsolete Luck code and enforce the 25% shop cap with an integer level.
- 🧹 Approved: remove tracked temporary scene backups and patch files.
- 🧪 Approved: delete the four pre-existing failing tests rather than repair them in this PR.

---

## 1. ✅ Setup and baseline

- [x] Fetched `origin`; local `main` was stale (`727fc87`), fast-forwarded to `origin/main` (`349a3d3`)
- [x] Created `refactor/architecture-audit` from `origin/main`
- [x] Stashed and restored the Godot-editor noise in the working tree (`stash@{0}` still holds the original `project.godot` edit)
- [x] Baseline via Godot MCP: editor connected, 0 errors, 9 scripts to be touched validate clean
- [x] `plan.md` created

⚠️ **Final verification pending.** The earlier headless run passed 11 tests and exposed four pre-existing failures, which were subsequently deleted by decision. The approved audit changes and updated regression tests have not yet been rerun. A clean headless checkout may need a Godot editor import for Dialogue Manager assets. Use a time cap for every test run.

Skills: `run`, `pstack:principle-prove-it-works`, `pstack:principle-sequence-verifiable-units`

## 2. ✅ Audit (read-only)

- [x] Re-read the touched files on the new base (they changed since the first read)
- [x] Sweep `scripts/`, `scenes/`, `resources/`, `tests/`
- [x] Group findings: correctness risk, maintainability, duplication, naming/style
- [x] Mark each: safe refactor / needs approval / document only
- [x] Blast-radius check on `Player.*`, signals, node paths

Result: 22 findings, listed below. No code changed in this stage.

### 🔎 Audit findings

Class: 🛠️ safe refactor (in scope) · ❓ needs your approval (behavior change) · 📝 document only

| # | Impact | Finding | Where | Class | Stage |
|---|--------|---------|-------|-------|-------|
| 1 | 🔴 correctness | Event-QTE reward writes `Player.energy` directly: no `energy_changed`, so the Energy label and Stats Shop stay stale | `event_qte_system.gd:162` | 🛠️ | 4 |
| 2 | 🔴 correctness | `EnergySystem.add()` never refreshes the label (`spend()` and Social Battery `add()` do) | `energy_system.gd:26` | 🛠️ | 4 |
| 3 | 🔴 correctness | Preload path `Trash 2.png` but the file is `Trash 2.PNG`: loads on macOS, breaks on case-sensitive systems (Linux/CI export) | `trash_qte.gd:15` | 🛠️ | 7 |
| 4 | 🔴 correctness | `test_stats_system.gd` is out of date: expects `Player.luck == 10` and `roll_luck_skip(0.24)`, but Luck is now a fraction and the method takes no argument. Likely failing on `main` already (to confirm) | `tests/test_stats_system.gd:56,64-67` | 🛠️ | 3 |
| 5 | 🟠 risk | Friend crisis sets HP to 0 with no game over | `friend_qte_manager.gd` | 🛠️ | 4 |
| 6 | 🟠 risk | Hangout adds +50 connection and calls the shared one-time Luck reward check | `friend_hangout.gd` | 🛠️ | 7 |
| 7 | 🟠 risk | Retry restores each friend's authored `friend_qte_timer_min/max` values | `friends_collection.gd` | 🛠️ | 7 |
| 8 | 🟠 maintainability | Luck shop progress uses an integer level; obsolete `get_luck_chance()` and `LUCK_CHANCE_PER_POINT` removed | `stats_system.gd` | 🛠️ | 7 |
| 9 | 🟠 maintainability | `luck_changed` emitted from 3 callers, `upgrade_luck()` does not emit; friend reward hardcodes `0.9` instead of `Player.MAX_LUCK` | `stats_system.gd:111`, `friend_qte_manager.gd:137-140` | 🛠️ | 4 |
| 10 | 🟠 maintainability | Player changes scenes on game over; nothing listens to `Player.game_over` | `player.gd:52-60` | 🛠️ | 5 |
| 11 | 🟠 maintainability | `play_time` ticks in Player (also in menus), so moving it changes timing | `player.gd:44` | 📝 | 5 |
| 12 | 🟠 maintainability | Hangout/day-transition state (`pending_hangout_friend`, `resume_after_day_transition`, `completed_hangouts`, `is_time_paused`) is written directly from 5 files | `day_system.gd`, `friend_hangout*.gd` | 📝 | 5 |
| 13 | 🟡 duplication | `SlicePaperQTE` copies `BaseQTE`'s `_process`, timeout and finish logic | `slice_qte.gd:49,221` | 🛠️ | 6 |
| 14 | 🟡 duplication | Friend-node spawn code copy-pasted in `_complete_recruitment` and `_restore_recruited_friends` | `recruitment_system.gd:170-216` | 🛠️ | 7 |
| 15 | 🟡 duplication | Literal `100` (max mood/connection) repeated 8 times; day `10` repeated in `DaySystem` | `friend_qte_manager.gd`, `day_system.gd` | 🛠️ | 7 |
| 16 | 🟡 types | Untyped system refs (`main.gd` `@onready`s, `StatsSystem.energy_system`, `recruitment_system` in several files) | `main.gd`, `stats_system.gd` | 🛠️ | 7 |
| 17 | 🟢 naming | File/class mismatches: `friend.gd`/`FriendNode`, `slice_qte.gd`/`SlicePaperQTE`, `num_formatter.gd`/`NumberFormatter`; rename touches scenes | `scripts/` | 📝 | 7 |
| 18 | 🟢 style | ~75 `print` diagnostics (19 in `event_qte_system.gd`); `social_battery_system.gd` comment has profanity | `scripts/` | 📝 | 7 |
| 19 | 🟢 hygiene | Removed 5 `.tmp` scene backups and both tracked `window-light-shadows.patch` copies | `scenes/main/`, `scenes/qte/`, repo root, `tests/` | 🛠️ | 7 |
| 20 | 🟢 data | Endings hardcode the strings `"Bully Guy"`/`"Bully Girl"` and the number `25` | `day_system.gd:125-145` | 📝 | 7 |

Found while writing the stage 3 tests:

| # | Impact | Finding | Where | Class | Stage |
|---|--------|---------|-------|-------|-------|
| 21 | 🔴 correctness | Shop Luck cap uses an integer upgrade level, so the 10th upgrade is the hard 25% cap | `stats_system.gd` | 🛠️ | 7 |
| 22 | 🟠 tests | Four pre-existing failing UI/recruitment tests deleted by decision; their underlying issues remain outside this PR | `tests/` | 🛠️ | 7 |

Still not covered by tests: hangout rewards, day transition, QTE result sprites.

Skills: `ponytail:ponytail-audit`, `pstack:how`, `pstack:blast-radius`, `pstack:thermo-nuclear-code-quality-review`, `mattpocock-skills:codebase-design`, `mattpocock-skills:domain-modeling`, `pstack:principle-minimize-reader-load`

## 3. ✅ Regression tests first

- [x] `tests/test_resource_ownership.gd`: Energy `add()` refreshes the label, event reward credits `int(lerp(20, 50, progress))`, friend Luck reward clamps at `MAX_LUCK` and emits `luck_changed` once
- [x] `tests/test_game_over.gd`: a friend crisis that reduces HP to 0 emits `game_over` and reaches the game-over scene
- [x] `tests/test_qte_lifecycle.gd`: `SlicePaperQTE` timeout, good cut, too-fast cut and too-slow cut each report once after the feedback delay
- [x] `tests/test_stats_system.gd` updated to the current Luck model and shop UI (finding 4)
- [x] Note which fail before the fix and which are pure characterization

### 🧪 Test status (headless, Godot 4.6.1, 45s cap each)

| Test | Result | Meaning |
|------|--------|---------|
| `test_resource_ownership` | ✅ pass | Was 🔴 3 failing before stage 4 (Energy label after `add()`, label and `energy_changed` after event reward) |
| `test_game_over` | 🕒 rerun pending | Updated to verify lethal friend crises trigger Game Over |
| `test_qte_lifecycle` | ✅ pass | Characterization, guards stage 6 |
| `test_stats_system` | 🕒 rerun pending | Updated to verify the 25% cap and reject an 11th purchase |
| `test_difficulty`, `test_luck_skip`, `test_sfx`, `test_shortcuts` | ✅ previous run passed | Untouched by the final audit changes |
| `test_friend_qte_timing` | 🕒 rerun pending | Updated to verify Retry restores authored timer ranges |
| `test_friend_alert`, `test_friend_list`, `test_friend_warning`, `test_friend_recruitment_rules` | 🗑️ deleted | Removed per decision; the underlying issues are not fixed in this PR |

Headless runs work after the editor re-imported the Dialogue Manager assets. Always run with a time cap: a test that hits a script error never reaches `quit()`.

Skills: `mattpocock-skills:tdd`, `pstack:tdd`, `pstack:principle-test-behavior-not-implementation`

## 4. ✅ Resource ownership

- [x] `energy_system.gd`: `add()` calls `update_energy_ui()`, dropped the duplicate refresh in `_on_tapped` (findings 2)
- [x] `event_qte_system.gd`: reward through `EnergySystem.add(int(reward))` (finding 1)
- [x] `player.gd`: `upgrade_luck()` emits `luck_changed`; removed the external emit in `stats_system.gd` (finding 9)
- [x] `friend_qte_manager.gd`: Luck reward via `Player.upgrade_luck()`, no hardcoded `0.9`; `luck_bonus_claimed` is still set before the signal fires
- [x] Friend crisis damage goes through `Player.take_damage(1)`, so lethal crises emit `game_over` (finding 5)

Previous verification: `test_resource_ownership` went from 🔴 3 failing to ✅. The final static Luck helper and Game Over changes still need a fresh run.

Behavior change to mention in the PR: the Energy label now updates right after an event reward (it used to stay stale until the next tap). The amount paid is unchanged.

Note: the Godot MCP is disconnected because the restored `project.godot` does not enable the MCP plugin. Headless tests still compile every touched script.

Skills: `pstack:principle-boundary-discipline`, `pstack:principle-fix-root-causes`, `pstack:principle-migrate-callers-then-delete-legacy-apis`, `pstack:principle-laziness-protocol`, `ponytail:ponytail`

## 5. ✅ Clarify Player's responsibility

- [x] `main.gd` connects `Player.game_over` and changes to `game_over.tscn` (finding 10)
- [x] Removed `Player._handle_game_over()` (its only caller was `take_damage`); Player still emits `hp_changed` and `game_over`, so its public API is unchanged
- [x] 📝 `play_time` tick stays in Player (finding 11). Recommendation for a later issue: move the tick to `DaySystem`, but note it also runs in menus today, so the move changes when time advances
- [x] 📝 Hangout and day-transition flags (`pending_hangout_friend`, `resume_after_day_transition`, `completed_hangouts`, `is_time_paused`) stay on Player (finding 12). Recommendation: group them in one small `DayFlow` state object owned by `DaySystem` once the hangout flow settles

Previous verification: all 9 runnable tests passed before the approved friend-crisis behavior change. The updated `test_game_over` needs a fresh run.

Skills: `pstack:principle-foundational-thinking`, `pstack:principle-model-the-domain`, `mattpocock-skills:codebase-design`, `pstack:blast-radius`

## 6. ✅ QTE lifecycle (minimal)

- [x] `slice_qte.gd`: dropped the copied `_process`; the per-frame cut check is now `_update_qte` and `BaseQTE._process` runs the timer (finding 13)
- [x] `_on_timeout` override refreshes the timer label first, so it still shows `0.0` before the failure
- [x] `start()` calls `super.start()` and then sets its own difficulty-based time; `_ready()` calls `super._ready()`
- [x] Kept Slice's own `_finish` (sound, sprites, 2s delay) with a one-line comment on why it cannot use `BaseQTE._finish`
- [x] `FriendQTE` / `FriendRecruitmentQTE` split checked: `FriendRecruitmentQTE` only sets the recruitment question and labels, then calls `super.start()`. No change needed
- [x] 📝 Not changed (you chose minimal): `WaxQTE._process` (its timeout scores the paint coverage, so it differs on purpose) and `FriendQTE.start()` (does not call `super.start()`). Both could move onto `_on_timeout` / `super.start()` in a later pass

Result: all 9 runnable tests pass, including all four paths of `test_qte_lifecycle` (timeout, good cut, too fast, too slow). One invisible difference: if a cut runs too long in the same frame the QTE times out, the timer label now shows `0.0` instead of its last value.

Skills: `pstack:principle-subtract-before-you-add`, `pstack:principle-redesign-from-first-principles`, `mattpocock-skills:codebase-design`

## 7. ✅ Data ownership, naming, typing and approved audit decisions

Completed (includes approved behavior changes; final verification pending):
- [x] `tests/test_recruitment_restore.gd`: new, covers restored and newly recruited friends, green before and after the refactor
- [x] Finding 3: `trash_qte.gd` preload path `Trash 2.png` → `Trash 2.PNG` (the file name in git)
- [x] Finding 14: `recruitment_system.gd` has one `_spawn_friend_node()` used by `_complete_recruitment` and `_restore_recruited_friends`
- [x] Finding 15: `FriendData.MAX_STAT` replaces the repeated `100` in `friend_qte_manager.gd` and `friend_hangout.gd`; `DaySystem.LAST_DAY` replaces the repeated `10`
- [x] Finding 5: lethal friend crises use `Player.take_damage(1)` and trigger Game Over.
- [x] Finding 6: hangouts call the shared one-time Luck reward helper after increasing connection.
- [x] Finding 7: Retry reloads each friend's authored QTE timer values.
- [x] Finding 8: documented the Luck ownership split and removed the obsolete Luck API.
- [x] Finding 19: removed the five `.tmp` backups and both `window-light-shadows.patch` copies.
- [x] Finding 21: replaced float-based shop tracking with an integer Luck level and a 25% cap.
- [x] Finding 22: deleted the four pre-existing failing tests and their UID files, as requested.

Deferred, with the reason:
- [ ] 📝 Finding 16 (types): the systems have no `class_name` (`EnergySystem`, `StatsSystem`, `RecruitmentSystem`), so typed references need new global names; deferred
- [ ] 📝 Finding 17 (file/class names: `friend.gd` / `FriendNode`, `num_formatter.gd` / `NumberFormatter`, `slice_qte.gd` / `SlicePaperQTE`): renaming touches scenes and `.tres` files
- [ ] 📝 Finding 18 (~75 `print` calls, one rude comment in `social_battery_system.gd`): kept, other developers may rely on them
- [ ] 📝 Finding 20 (endings hardcode `"Bully Guy"`, `"Bully Girl"`, `25`): belongs in data, but it is a design change

Previous verification: all 10 runnable tests passed before the final approved audit changes. Rerun pending.

Skills: `pstack:principle-type-system-discipline`, `mattpocock-skills:domain-modeling`, `pstack:technical-writing`, `pstack:deslop`, `pstack:no-comments`

## 8. 🔄 Verify, review and PR

- [x] Added `tests/test_gameplay_smoke.gd` (tap, upgrade, Social Battery, recruit, friend QTE, queued QTE, endings).
- [ ] Re-run the headless suite after applying the approved audit decisions; the GitHub connection returned no workflow runs for the updated commit and cannot launch Godot locally.
- [ ] ⚠️ Manual playthrough in the editor: not done. The Godot MCP is off (the restored `project.godot` does not enable its plugin), so `validate_scripts`/`get_errors` could not run either. The previous headless run compiled the earlier branch state; latest edits are not yet verified. To do by hand: tapping/Energy, upgrades, Social Battery, friend select/recruit, friend and event QTEs (incl. Luck skip), pause/resume, game over and win
- [x] `code-review` (medium): 7 findings, none caused by this branch. 1 nit fixed (stale "100" text), the rest are pre-existing bugs or notes already listed above
- [ ] `simplify` and `pstack:thermos` not run (thermos starts subagents, which were not requested)
- [x] PR #77 is open and the branch has been synchronized with the latest `main`.
- [x] Keep `plan.md` in the PR as the audit record.
- [x] PR description updated to reflect the approved decisions.

Skills: `pstack:principle-prove-it-works`, `code-review`, `simplify`, `pstack:thermos`, `pstack:make-pr-easy-to-review`, `mattpocock-skills:pr`
