#!/bin/sh
set -eu

usage() {
    printf 'Использование: %s -t <token>\n' "${0##*/}"
}

token=
while getopts ':t:h' option; do
    case "$option" in
        t) token=$OPTARG ;;
        h) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done
shift "$((OPTIND - 1))"

if [ -z "$token" ] || [ "$#" -ne 0 ]; then
    usage >&2
    exit 2
fi

script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
BOT_TOKEN=$token exec sbcl --script "$script_dir/bot.lisp"
