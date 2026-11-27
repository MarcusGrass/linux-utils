#!/usr/bin/env bash
set -euo pipefail

trace='File[[:blank:]]+"([^"]+)",[[:blank:]]+line[[:blank:]]+([0-9]+)'
word='[[:alnum:]_./~+-]+'
colon=':[0-9]+(:[0-9]+)?(-[0-9]+(:[0-9]+)?)?'
anchor='#L[0-9]+(-L?[0-9]+)?'
paren='\([0-9]+(,[[:blank:]]*[0-9]+)?\)'

# Without a location suffix, require a slash or extension to avoid matching prose.
bare='([[:alnum:]_.~+-]*/)+[[:alnum:]_.+-]+|[[:alnum:]_.+-]+\.[[:alnum:]_+-]+'
hint="$trace|($word)($colon|$anchor|$paren)|$bare"

if [[ ${1-} == --hint-regex ]]; then
    printf "regex = '%s'\n" "$hint"
    exit 0
fi

if (( $# != 2 )); then
    echo 'Usage: rr-open RUSTROVER_LAUNCHER FILE_REFERENCE' >&2
    exit 2
fi

launcher=$1
whole="^($hint)$"
if ! [[ $2 =~ $whole ]]; then
    printf 'Unrecognized file reference: %s\n' "$2" >&2
    exit 2
fi

# Groups 2/3 are the traceback path/line; 4/5 are the ordinary path/suffix.
path=${BASH_REMATCH[2]:-${BASH_REMATCH[4]:-$2}}
line=${BASH_REMATCH[3]:-1}
suffix=${BASH_REMATCH[5]:-}
column=

# Read only the first position, never the part after a range's hyphen.
start='([0-9]+)([:,][[:blank:]]*([0-9]+))?'
if [[ $suffix =~ $start ]]; then
    line=${BASH_REMATCH[1]}
    column=${BASH_REMATCH[3]:-}
fi

# Alacritty passes ~/ literally; no shell has expanded it.
case $path in '~/'*) path="$HOME/${path:2}" ;; esac
path=$(realpath -e -- "$path")

args=(--line "$line")
if [[ -n $column ]]; then
    args+=(--column "$column")
fi
exec "$launcher" "${args[@]}" "$path"
