#!/usr/bin/env bash

# --- begin runfiles.bash initialization v3 ---
set -uo pipefail
f=bazel_tools/tools/bash/runfiles/runfiles.bash
source "${RUNFILES_DIR:-/dev/null}/$f" 2>/dev/null ||
  source "$(grep -sm1 "^$f " "${RUNFILES_MANIFEST_FILE:-/dev/null}" | cut -d ' ' -f 2-)" 2>/dev/null ||
  source "$0.runfiles/$f" 2>/dev/null ||
  source "$(grep -sm1 "^$f " "$0.runfiles_manifest" | cut -d ' ' -f 2-)" 2>/dev/null ||
  source "$(grep -sm1 "^$f " "$0.exe.runfiles_manifest" | cut -d ' ' -f 2-)" 2>/dev/null ||
  {
    echo >&2 "ERROR: cannot find $f"
    exit 1
  }
f=
set -e
# --- end runfiles.bash initialization v3 ---

single="$(rlocation "$1")"
project="$(rlocation "$2")"

for docs in "$single" "$project"; do
  old="$docs/older/1.0"
  member=api/com.example/-foo/value.html
  grep -Fq '"version":"2.0"' "$docs/version.json"
  grep -Fq '"version":"1.0"' "$old/version.json"
  grep -Fq 'class="versions-dropdown-button-text">2.0<' "$docs/index.html"
  grep -Fq 'href="older/1.0/index.html"' "$docs/index.html"
  grep -Fq 'class="versions-dropdown-button-text">1.0<' "$old/index.html"
  grep -Fq 'href="../../index.html"' "$old/index.html"
  grep -Fq 'href="../../../styles/multimodule.css"' "$docs/$member"
  test -s "$docs/styles/multimodule.css"
  grep -Fq "href=\"../../../older/1.0/$member\"" "$docs/$member"
  grep -Fq "href=\"../../../../../$member\"" "$old/$member"
  test -s "$docs/not-found-version.html"
  if grep -R -Eq "bazel-out|[/\\\\]sandbox[/\\\\]" "$docs"; then
    echo "Versioned output contains a build-time path" >&2
    exit 1
  fi
done

grep -Fq 'href="../../../not-found-version.html?v=1.0"' "$single/api/com.example/-bar/index.html"
grep -Fq 'href="../not-found-version.html?v=1.0"' "$project/data/index.html"
grep -Fq 'rules_dokka aggregate footer' "$project/index.html"

combined="$(rlocation "$3")"
grep -Fq 'href="older/1.0/index.html"' "$combined/index.html"
grep -Fq 'href="older/2.0/index.html"' "$combined/index.html"
grep -Fq 'href="../../index.html"' "$combined/older/1.0/index.html"
test ! -e "$combined/older/2.0/older"
