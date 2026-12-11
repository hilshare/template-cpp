#!/bin/sh
# Gets each dependency at a pinned commit into third-party/. An existing checkout at that
# commit stays, with its tracked files reset to the commit, so a tree from an older cache keeps
# no edits.
set -eu
cd "$(dirname "$0")"

fetch() { # <directory> <repository> <commit>
    if [ "$(git -C "third-party/$1" rev-parse HEAD 2> /dev/null || true)" = "$3" ]; then
        git -C "third-party/$1" reset -q --hard
        return
    fi
    rm -rf "third-party/$1"
    git init -q "third-party/$1"
    git -C "third-party/$1" fetch -q --depth 1 "$2" "$3"
    git -C "third-party/$1" checkout -q FETCH_HEAD
}

# A pinned commit of the master branch.
fetch libtock-c https://github.com/tock/libtock-c 8dad482b65b37ce5eb2c79f9fd6894bca771de71
# The crt0 of libtock-c 658273f8 and of tock/libtock-c#606: a NULL entry of the GOT or of
# .rel.data stays NULL, so a weak undefined symbol reads NULL. crt0 calls each .init_array entry
# before main, and each .fini_array entry at exit. fetch leaves the checkout clean, so the patch
# always applies.
git -C third-party/libtock-c apply "$PWD/libtock-c-init-array.patch"
# The check code of the app: hilshare/run.h.
fetch run https://github.com/hilshare/run 1176876874b5042c86e491fd9aaffb6cf5cbeaab
