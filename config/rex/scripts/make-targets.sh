#!/bin/sh

pause() {
    if [ -t 0 ]; then
        printf '\nPress Enter to close… '
        IFS= read -r _ || :
    fi
}

fail() {
    printf '%s\n' "$*" >&2
    pause
    exit 1
}

start_dir=$(pwd -P) || fail 'Cannot resolve the current directory.'

# Search up from the focused pane, using GNU Make's filename order.
while :; do
    for makefile in GNUmakefile makefile Makefile; do
        if [ -f "$makefile" ]; then
            break 2
        fi
    done
    dir=$(pwd -P) || fail 'Cannot resolve the current directory.'
    [ "$dir" != / ] || fail "No Makefile found in $start_dir or its parents."
    cd -P .. || fail 'Cannot open the parent directory.'
done

command -v fzf >/dev/null 2>&1 || fail 'Install fzf to pick a Makefile target.'
make_cmd=make
if ! make --version 2>/dev/null | grep -q '^GNU Make '; then
    make_cmd=gmake
    command -v gmake >/dev/null 2>&1 || fail 'GNU Make is required.'
fi

# Ask Make about an empty goal instead of inspecting the default recipe.
# This still evaluates Makefiles (including shell expansions and includes).
probe=__rex_list_targets_$$
status=0
database=$(printf '.PHONY: %s\n%s: ;\n' "$probe" "$probe" |
    LC_ALL=C "$make_cmd" -pqr -f "$makefile" -f - -- "$probe") || status=$?
# In question mode 1 means an update is needed, not a parse error.
[ "$status" -le 1 ] || fail "Could not read targets from $makefile."

targets=$(printf '%s\n' "$database" | LC_ALL=C awk -v probe="$probe" '
    /^# Files$/ { files = 1; next }
    /^# files hash-table stats:/ { exit }
    !files { next }
    /^# Not a target:/ { skip = 1; next }
    /^[^#[:space:]][^:]*:/ {
        target = $0
        sub(/:.*/, "", target)
        if (!skip && target != probe && target !~ /[%=]/ &&
            target !~ /^\.(PHONY|SUFFIXES|DEFAULT|PRECIOUS|INTERMEDIATE|SECONDARY|NOTINTERMEDIATE|SECONDEXPANSION|DELETE_ON_ERROR|IGNORE|LOW_RESOLUTION_TIME|SILENT|EXPORT_ALL_VARIABLES|NOTPARALLEL|ONESHELL|POSIX|WAIT)$/)
            print target
        skip = 0
    }
' | LC_ALL=C sort -u)
[ -n "$targets" ] || fail "No runnable targets found in $makefile."

status=0
target=$(printf '%s\n' "$targets" | FZF_DEFAULT_OPTS= FZF_DEFAULT_OPTS_FILE= fzf \
    --prompt='make > ' --header="$(pwd -P)/$makefile") || status=$?
case "$status" in
    0) [ -n "$target" ] || exit 0 ;;
    1|130) exit 0 ;; # No selection or cancelled.
    *) fail 'Could not open the target picker.' ;;
esac

printf '$ %s %s\n' "$make_cmd" "$target"
status=0
"$make_cmd" -f "$makefile" -- "$target" || status=$?
printf '\nMake exited with status %s.\n' "$status"
pause
exit "$status"
