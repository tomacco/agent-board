# Changelog

## Unreleased

- Quiet: a middle setting between free and hands off. Agents may work and use the mouse, but may not speak or play sounds. The panel shows three choices (Free, Quiet, Hands off); `boardctl quiet on|off|toggle|status` does the same from a shell. `boardd` kills voice and sound processes while it is on, and the hook refuses commands that make sound. Tests: 30 checks.
- Avatar tile: choose the avatar shown while an agent speaks, turn it on or off, set its size, run a silent demo or a talking demo, and start or end a spoken conversation. The tile appears when an avatar tool is linked at `~/.agent-board/avatar`, and it only calls that tool's commands.
- Avatar tile: a button sends away the avatar that is on screen, and a Camera row picks the camera for head tracking, switches tracking, approach and looking, and starts the calibration. The camera list is read when the panel opens, never on the timer, because asking for it starts the avatar's camera helper for a moment.

## 0.1.0 (2026-10-15)

First release as its own project, split from Agents Mission Control.

- Menu bar pill with three tiles: hands off, caffeinate, and projects serving on localhost.
- Hands-off enforcement in two layers: the `boardd` LaunchAgent and a Claude Code `PreToolUse` hook.
- `uninstall.sh` removes the app, its LaunchAgents, the hook and `~/.agent-board`.
- Tests: `tests/test-hands-off.sh` (18 checks).
