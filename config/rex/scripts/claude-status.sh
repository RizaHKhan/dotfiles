#!/bin/sh
# Claude captures hook stdout, so send Rex's status report to the pane's TTY.
[ -n "${REX_BLOCK:-}" ] || exit 0

case "${1:-}" in
    SessionStart|Stop) report='state=idle' ;;
    UserPromptSubmit|PostToolUse|PostToolUseFailure) report='state=working' ;;
    PermissionRequest) report='state=blocked:kind=permission' ;;
    SessionEnd) report='state=clear' ;;
    *) exit 0 ;;
esac

emit() { printf '\033]7501;%s:app=claude-code\007' "$report"; }

# Hooks run without a controlling terminal, so /dev/tty fails; use the nearest ancestor's tty.
{ emit > /dev/tty; } 2>/dev/null && exit 0

pid=$$
while [ -n "$pid" ] && [ "$pid" -gt 1 ]; do
    tty=$(ps -o tty= -p "$pid" 2>/dev/null | tr -d ' ')
    case "$tty" in
        ''|'?'|'??') ;;
        *) { emit > "/dev/$tty"; } 2>/dev/null; exit 0 ;;
    esac
    pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
done
