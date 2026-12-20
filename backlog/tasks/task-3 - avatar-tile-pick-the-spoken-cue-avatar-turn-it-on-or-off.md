---
id: task-3
title: "Avatar tile: pick the spoken-cue avatar, turn it on or off, size, demo"
status: In Progress
assignee: [claude]
created_date: 2026-12-19
updated_date: 2026-12-20
labels: []
dependencies: []
---

## Description

A tile that controls an external avatar tool through its own commands. Hidden when the tool is not linked at ~/.agent-board/avatar.

## Acceptance Criteria

- [ ] Tile hidden when ~/.agent-board/avatar/dangle is absent
- [ ] Picker, on/off, size and demo call the tool's commands; the panel edits no file of the tool
- [ ] Demo is disabled while hands off is on

## Handoff

- 2026-12-19 20:09Z · claude · avatar-tile: claimed. Next: Add AvatarStatus to the model and AvatarTile to the panel, verify with --preview
- 2026-12-19 20:11Z · claude · avatar-tile: Avatar tile built on branch avatar-tile, installed and running. Verified by --preview capture and by running every dangle control command. Not committed: the owner has not asked for a commit. Next: Owner tries the tile; then commit on avatar-tile and close task-3 with the commit as evidence.
- 2026-12-19 20:14Z · claude · avatar-tile: Avatar tile plus a talking-demo button (runs ~/.agent-board/avatar/demo when present). Installed and running, not committed. Next: Owner tries both demo buttons; then commit on avatar-tile and close task-3.
- 2026-12-19 21:05Z · claude · avatar-tile: Avatar tile now also has a conversation button (mic) that starts and stops ~/.agent-board/avatar/talk. Installed and running, not committed. Next: Owner tries a spoken conversation from the mic button; then commit on avatar-tile and close task-3.
- 2026-12-20 13:43Z · claude · avatar-tile: Avatar tile (pick, on/off, size, silent demo, talking demo, conversation) and Quiet mode (flag, boardd, hook, 30 tests, three-way control in the Agents tile) built, installed and running. Committed on avatar-tile, not pushed. Next: Owner reviews the enforcement change (bin/boardd, hooks/hands-off-guard.sh), then push the branch and open a PR. Follow-ups are in tomacco/robot-avatar issues 2 and 3.

## Evidence

## Final Summary
