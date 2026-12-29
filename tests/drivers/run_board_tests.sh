#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
root="$here/../.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
xcrun clang++ -std=c++20 -Wall -Wextra -Werror -O1 -fsanitize=address,undefined \
    -I"$root/platform" "$here/board_host_test.cpp" -o "$work/board"
"$work/board"
xcrun clang -std=c11 -Wall -Wextra -Werror -O1 "$root/tests/lse_decode_test.c" -o "$work/lse"
"$work/lse"
