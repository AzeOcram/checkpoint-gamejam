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

## 2. ✅ Audit (read-only)

- [x] Re-read the touched files on the new base (they changed since the first read)
- [x] Sweep `scripts/`, `scenes/`, `resources/`, `tests/`
- [x] Group findings: correctness risk, maintainability, duplication, naming/style
- [x] Mark each: safe refactor / needs approval / document only
- [x] Blast-radius check on `Player.*`, signals, node paths

Result: 20 findings, listed below. No code changed in this stage.

### 🔎 Audit findings

Class: 🛠️ safe refactor (in scope) · ❓ needs your approval (behavior change) · 📝 document only

| # | Impact | Finding | Where | Class | Stage |
|---|--------|---------|-------|-------|-------|
| 1 | 🔴 correctness | Event-QTE reward writes `Player.energy` directly: no `energy_changed`, so the Energy label and Stats Shop stay stale | `event_qte_system.gd:162` | 🛠️ | 4 |
| 2 | 🔴 correctness | `EnergySystem.add()` never refreshes the label (`spend()` and Social Battery `add()` do) | `energy_system.gd:26` | 🛠️ | 4 |
| 3 | 🔴 correctness | Preload path `Trash 2.png` but the file is `Trash 2.PNG`: loads on macOS, breaks on case-sensitive systems (Linux/CI export) | `trash_qte.gd:15` | 🛠️ | 7 |
| 4 | 🔴 correctness | `test_stats_system.gd` is out of date: expects `Player.luck == 10` and `roll_luck_skip(0.24)`, but Luck is now a fraction and the method takes no argument. Likely failing on `main` already (to confirm) | `tests/test_stats_system.gd:56,64-67` | 🛠️ | 3 |
| 5 | 🟠 risk | Friend crisis sets HP to 0 with no game over | `friend_qte_manager.gd:189` | 📝 (decided) | 4 |
| 6 | 🟠 risk | Hangout adds +50 connection but skips `check_luck_reward`; a friend at 100 no longer gets QTEs, so their Luck bonus is never claimed | `friend_hangout.gd:37` | ❓ | 7 |
| 7 | 🟠 risk | Retry does not restore `friend_qte_timer_min/max`, which crises reduce "permanently" | `friends_collection.gd:62` | ❓ | 7 |
| 8 | 🟠 maintainability | Luck lives in 3 places: `shop_luck`, `Player.luck`, derived `get_value("luck")`. `get_luck_chance()` and `LUCK_CHANCE_PER_POINT` are dead leftovers from the old points model (only the stale test uses them) | `stats_system.gd:36,120` | 🛠️ comment, ❓ delete | 7 |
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
| 19 | 🟢 hygiene | Junk tracked in git: 5 `.tmp` scene backups, 2 copies of `window-light-shadows.patch` | `scenes/main/*.tmp`, `scenes/qte/*.tmp`, repo root, `tests/` | ❓ | 7 |
| 20 | 🟢 data | Endings hardcode the strings `"Bully Guy"`/`"Bully Girl"` and the number `25` | `day_system.gd:125-145` | 📝 | 7 |

Found while writing the stage 3 tests:

| # | Impact | Finding | Where | Class | Stage |
|---|--------|---------|-------|-------|-------|
| 21 | 🔴 correctness | Shop Luck cap fails on float rounding: 10 additions of `0.025` give `0.24999999999999997`, so `is_maxed("luck")` stays false and an 11th upgrade is sold. Player Luck reaches 27.5% instead of 25% and Energy is spent | `stats_system.gd:76-78` | ❓ | 7 |
| 22 | 🟠 tests | Four existing tests already fail on `origin/main`: `test_friend_alert` (null `friend_info_panel`), `test_friend_list` (card sort), `test_friend_warning` (null seat), `test_friend_recruitment_rules` (names `Player` at compile time) | `tests/` | ❓ | 7 |

Still not covered by tests: hangout rewards, day transition, QTE result sprites.

Skills: `ponytail:ponytail-audit`, `pstack:how`, `pstack:blast-radius`, `pstack:thermo-nuclear-code-quality-review`, `mattpocock-skills:codebase-design`, `mattpocock-skills:domain-modeling`, `pstack:principle-minimize-reader-load`

## 3. ✅ Regression tests first

- [x] `tests/test_resource_ownership.gd`: Energy `add()` refreshes the label, event reward credits `int(lerp(20, 50, progress))`, friend Luck reward clamps at `MAX_LUCK` and emits `luck_changed` once
- [x] `tests/test_game_over.gd`: HP 0 emits `game_over` and reaches the game-over scene; a friend crisis does not (decision locked in)
- [x] `tests/test_qte_lifecycle.gd`: `SlicePaperQTE` timeout, good cut, too-fast cut and too-slow cut each report once after the feedback delay
- [x] `tests/test_stats_system.gd` updated to the current Luck model and shop UI (finding 4)
- [x] Note which fail before the fix and which are pure characterization

### 🧪 Test status (headless, Godot 4.6.1, 45s cap each)

| Test | Result | Meaning |
|------|--------|---------|
| `test_resource_ownership` | ✅ pass | Was 🔴 3 failing before stage 4 (Energy label after `add()`, label and `energy_changed` after event reward) |
| `test_game_over` | ✅ pass | Characterization, guards stage 5 |
| `test_qte_lifecycle` | ✅ pass | Characterization, guards stage 6 |
| `test_stats_system` | ✅ pass | Fixed; shop cap checks left out until finding 21 is decided |
| `test_difficulty`, `test_friend_qte_timing`, `test_luck_skip`, `test_sfx`, `test_shortcuts` | ✅ pass | Untouched |
| `test_friend_alert` | ⚠️ errors | Already broken on `origin/main` (finding 22) |
| `test_friend_list` | ⚠️ 1 fail | Already broken on `origin/main` (finding 22) |
| `test_friend_warning` | ⚠️ errors | Already broken on `origin/main` (finding 22) |
| `test_friend_recruitment_rules` | ⚠️ errors | Already broken on `origin/main` (finding 22) |

Headless runs work after the editor re-imported the Dialogue Manager assets. Always run with a time cap: a test that hits a script error never reaches `quit()`.

Skills: `mattpocock-skills:tdd`, `pstack:tdd`, `pstack:principle-test-behavior-not-implementation`

## 4. ✅ Resource ownership

- [x] `energy_system.gd`: `add()` calls `update_energy_ui()`, dropped the duplicate refresh in `_on_tapped` (findings 2)
- [x] `event_qte_system.gd`: reward through `EnergySystem.add(int(reward))` (finding 1)
- [x] `player.gd`: `upgrade_luck()` emits `luck_changed`; removed the external emit in `stats_system.gd` (finding 9)
- [x] `friend_qte_manager.gd`: Luck reward via `Player.upgrade_luck()`, no hardcoded `0.9`; `luck_bonus_claimed` is still set before the signal fires
- [x] 📝 Crisis `Player.hp` write stays, with a comment pointing at `tests/test_game_over.gd` (finding 5)

Result: `test_resource_ownership` went from 🔴 3 failing to ✅. `test_game_over`, `test_qte_lifecycle`, `test_stats_system`, `test_luck_skip`, `test_friend_qte_timing`, `test_difficulty`, `test_shortcuts`, `test_sfx` all still pass.

Behavior change to mention in the PR: the Energy label now updates right after an event reward (it used to stay stale until the next tap). The amount paid is unchanged.

Note: the Godot MCP is disconnected because the restored `project.godot` does not enable the MCP plugin. Headless tests still compile every touched script.

Skills: `pstack:principle-boundary-discipline`, `pstack:principle-fix-root-causes`, `pstack:principle-migrate-callers-then-delete-legacy-apis`, `pstack:principle-laziness-protocol`, `ponytail:ponytail`

## 5. ✅ Clarify Player's responsibility

- [x] `main.gd` connects `Player.game_over` and changes to `game_over.tscn` (finding 10)
- [x] Removed `Player._handle_game_over()` (its only caller was `take_damage`); Player still emits `hp_changed` and `game_over`, so its public API is unchanged
- [x] 📝 `play_time` tick stays in Player (finding 11). Recommendation for a later issue: move the tick to `DaySystem`, but note it also runs in menus today, so the move changes when time advances
- [x] 📝 Hangout and day-transition flags (`pending_hangout_friend`, `resume_after_day_transition`, `completed_hangouts`, `is_time_paused`) stay on Player (finding 12). Recommendation: group them in one small `DayFlow` state object owned by `DaySystem` once the hangout flow settles

Result: all 9 runnable tests pass, including `test_game_over`, which checks that HP reaching 0 still opens the game-over scene.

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

## 7. ✅ Data ownership, naming and typing (safe items only)

Done (all behavior-preserving, all tests green):
- [x] `tests/test_recruitment_restore.gd`: new, covers restored and newly recruited friends, green before and after the refactor
- [x] Finding 3: `trash_qte.gd` preload path `Trash 2.png` → `Trash 2.PNG` (the file name in git)
- [x] Finding 14: `recruitment_system.gd` has one `_spawn_friend_node()` used by `_complete_recruitment` and `_restore_recruited_friends`
- [x] Finding 15: `FriendData.MAX_STAT` replaces the repeated `100` in `friend_qte_manager.gd` and `friend_hangout.gd`; `DaySystem.LAST_DAY` replaces the repeated `10`
- [x] Finding 8 (comment half): `stats_system.gd` now says what `shop_luck` and `Player.luck` each hold

Left alone, with the reason:
- [ ] ❓ Finding 6 (hangout skips the Luck reward), 7 (Retry keeps lowered friend timers), 21 (Luck cap float rounding): they change gameplay and need your decision
- [ ] ❓ Finding 8 (delete dead `get_luck_chance` / `LUCK_CHANCE_PER_POINT`), 19 (junk `.tmp` and `.patch` files tracked in git), 22 (four tests already failing on `origin/main`): need your decision
- [ ] 📝 Finding 16 (types): the systems have no `class_name` (`EnergySystem`, `StatsSystem`, `RecruitmentSystem`), so typed references need new global names; deferred
- [ ] 📝 Finding 17 (file/class names: `friend.gd` / `FriendNode`, `num_formatter.gd` / `NumberFormatter`, `slice_qte.gd` / `SlicePaperQTE`): renaming touches scenes and `.tres` files
- [ ] 📝 Finding 18 (~75 `print` calls, one rude comment in `social_battery_system.gd`): kept, other developers may rely on them
- [ ] 📝 Finding 20 (endings hardcode `"Bully Guy"`, `"Bully Girl"`, `25`): belongs in data, but it is a design change

Result: all 10 runnable tests pass.

Skills: `pstack:principle-type-system-discipline`, `mattpocock-skills:domain-modeling`, `pstack:technical-writing`, `pstack:deslop`, `pstack:no-comments`

## 8. 🔄 Verify, review and PR

- [x] Full suite run: 11 pass; the same 4 tests that failed on `origin/main` still fail identically (finding 22). Added `tests/test_gameplay_smoke.gd` (tap, upgrade, Social Battery, recruit, friend QTE, queued QTE, endings)
- [ ] ⚠️ Manual playthrough in the editor: not done. The Godot MCP is off (the restored `project.godot` does not enable its plugin), so `validate_scripts`/`get_errors` could not run either. Headless tests compiled every touched script. To do by hand: tapping/Energy, upgrades, Social Battery, friend select/recruit, friend and event QTEs (incl. Luck skip), pause/resume, game over and win
- [x] `code-review` (medium): 7 findings, none caused by this branch. 1 nit fixed (stale "100" text), the rest are pre-existing bugs or notes already listed above
- [ ] `simplify` and `pstack:thermos` not run (thermos starts subagents, which were not requested)
- [x] PR description drafted in `pr-description.md` (not committed; delete after the PR is opened)
- [ ] ⏳ Push and open the PR: waiting for your approval
- [ ] Decide whether `plan.md` stays in the PR or is dropped before pushing

Skills: `pstack:principle-prove-it-works`, `code-review`, `simplify`, `pstack:thermos`, `pstack:make-pr-easy-to-review`, `mattpocock-skills:pr`
