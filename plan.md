# 🔔 Issue #71: Friend alert visible behind open panels

Issue: https://github.com/AzeOcram/checkpoint-gamejam/issues/71
Branch: `fix/friend-alert-visibility` (from `origin/main` @ `051ecae`)

**Goal:** friend alerts stay visible while a panel is open. No change to alert timing, prioritization or the QTE queue.

**Legend:** ✅ done · 🔄 in progress · ⏳ not started · ⚠️ blocked · 📝 documented only · ❓ needs the user's decision

## 📊 Progress

| # | Stage | Status |
|---|-------|--------|
| 1 | Confirm the cause | ✅ Done (by reading layers; no visual check yet) |
| 2 | Failing test | ✅ Done |
| 3 | Minimal fix | ✅ Done |
| 4 | Verify and review | 🔄 Tests run; review and manual check left |

## 🔍 Findings so far

- `FriendWarning` banner is a `CanvasLayer` at layer 60. The panels (`FriendsPanel`, `StatsShop`, `PauseMenu`) are `Control`s on layer 0, so the banner is already above them.
- The per-seat visuals (`! N` label, `-Mood`, `CRISIS!`, `-Ns` popups) are children of `FriendMapNode`, inside `WorldCanvas` (`layer = -1`). A `z_index` (`ALERT_Z_INDEX = 90`) only orders inside one canvas layer, so every panel covers them.
- Layers above the banner: `FriendHangout*` (90) and the dialogue balloon (100). Those are meant to cover it.
- `HideWhenPaused` already hides floating CanvasLayer feedback during a QTE or pause. An overlay for seat alerts must use it, or it would draw over the QTE.

## ✅ Decisions made

- Keep the current UI architecture. No re-parenting of the map.
- One commit per file, no Claude signatures.

## 1. 🔄 Confirm the cause

- [ ] Run the game, open the friend list and the shop while a friend alerts or hits a crisis, and check what is covered
- [ ] Check the layer order in `main.tscn` against the list above

Skills: `mattpocock-skills:diagnosing-bugs`, `pstack:how`

## 2. ⏳ Failing test

- [ ] Extend `tests/test_friend_warning.gd` (or add `tests/test_alert_layers.gd`): seat alert visuals must sit on a canvas layer above the panels and below the banner, and hide while a QTE is active
- [ ] Run it red before the fix

Skills: `mattpocock-skills:tdd`

## 3. ⏳ Minimal fix

- [ ] Draw the seat alert visuals on an overlay `CanvasLayer` (below the banner, above the panels, using `hide_when_paused.gd`)
- [ ] Keep `FriendMap._restack` and mouse picking as they are

Skills: `pstack:blast-radius`, `ponytail:ponytail`

## 4. ⏳ Verify and review

- [ ] Whole suite against the baseline from `origin/main`
- [ ] `code-review` on the diff
- [ ] Manual check with each panel open and 0, 1 and 2+ pending alerts

Skills: `pstack:principle-prove-it-works`, `code-review`, `simplify`

## 📝 Results

- Fix: `FriendMapNode` puts the `! N` label and the mood/crisis/time popups on a per-seat `CanvasLayer` (layer 55, `hide_when_paused.gd`). It sits above the panels (0) and below the banner (60).
- `test_friend_warning` was red on the layer checks, now green. Its map path, and `test_friend_alert`'s, were stale (`WorldCanvas/Map/FriendMap`).
- ⚠️ `test_friend_alert` still fails ("clicking an alerted friend reaches that friend"); it fails the same way without this change. `test_friend_list`, `test_friend_qte_timing` and `test_stats_system` also fail or hang on `origin/main` paths; ignored by request.
- Not verified: in-editor look with each panel open; the layer offset assumes the map is not scaled.
