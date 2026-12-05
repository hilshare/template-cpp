#!/bin/sh
# Gets each dependency at a pinned commit into third-party/. An existing checkout at that
# commit stays.
set -eu
cd "$(dirname "$0")"

fetch() { # <directory> <repository> <commit>
    if [ "$(git -C "third-party/$1" rev-parse HEAD 2> /dev/null || true)" = "$3" ]; then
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
# before main, and each .fini_array entry at exit. A checkout that passes the reverse check
# already has the patch.
if ! git -C third-party/libtock-c apply --reverse --check "$PWD/libtock-c-init-array.patch" 2> /dev/null; then
    git -C third-party/libtock-c apply "$PWD/libtock-c-init-array.patch"
fi
# The check code of the app: hilshare/run.h.
fetch run https://github.com/hilshare/run b34fbf0e7acf7d872e2b2f8c9b1ec1fe8dff9493
