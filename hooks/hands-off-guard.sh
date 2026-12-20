#!/bin/zsh
# Claude Code PreToolUse hook (Bash). While hands-off is on, refuse commands that speak, play
# sounds or drive the mouse/keyboard, and tell the agent to carry on headless without retrying.
# While only quiet is on, refuse commands that make sound and allow the rest.
FLAG=${BOARD_FLAG:-$HOME/.agent-board/hands-off}
QUIET=${BOARD_QUIET:-$HOME/.agent-board/quiet}
[[ -e $FLAG || -e $QUIET ]] || exit 0
cmd=$(/usr/bin/plutil -extract tool_input.command raw -o - - 2>/dev/null)
if [[ -e $FLAG ]]; then
  if print -r -- "$cmd" | /usr/bin/grep -Eq '(^|[^[:alnum:]_-])(say|afplay|cliclick|uidriver|ui-check(\.sh)?)([^[:alnum:]_-]|$)|osascript.*(say |click|keystroke|key code)'; then
    print -u2 "Hands-off is ON: the person at this Mac has blocked agents from speaking, playing sounds or using the mouse/keyboard (Agent Board panel). Do not retry or work around it. Continue headless work, and leave GUI checks and audio cues for when they turn it off (check with boardctl status)."
    exit 2
  fi
  exit 0
fi
# Quiet: work and input are allowed, sound is not. A bare `say` is left alone: on this Mac it may be a wrapper that
# shows the words without speaking them, and boardd kills the real voice either way.
if print -r -- "$cmd" | /usr/bin/grep -Eq '(^|[^[:alnum:]_-])afplay([^[:alnum:]_-]|$)|/usr/bin/say([^[:alnum:]_-]|$)|osascript.*(say |beep)'; then
  print -u2 "Quiet is ON: the person at this Mac has asked agents not to speak or play sounds (Agent Board panel). Do not retry or work around it. Carry on working; a plain say command is fine if it only shows the words (check with boardctl quiet status)."
  exit 2
fi
exit 0
