#!/usr/bin/env bash
# Known advisories (osv.dev) in one package's lockfiles or runtime closure.
#   scripts/vulns.sh scan <attr>             JSON array of {key, ids, package, version, ecosystem, cvss, source}
#   scripts/vulns.sh closure <attr>          the same array for the Python packages in its closure; needs nixploit on PATH, with its PyPI feed
#   scripts/vulns.sh shipped <attr> <file>   the scan in <file> without dependencies missing from the built package; needs rust-audit-info on PATH
#   scripts/vulns.sh introduced <old> <new>  entries of <new> whose advisory key is absent from <old>
#   scripts/vulns.sh table <file>            markdown table
# Scans the checked-in npm lockfile (passthru.npmLock) and lockfiles at the top of an unpacked src.
# Python dependencies come from nixpkgs, so a package bump cannot fix them: `closure` is for the weekly digest, not a gate.
set -euo pipefail
cd "$(dirname "$0")/.."
case $1 in
scan)
  attr=$2
  ev() { nix eval --json -f default.nix "$attr" --apply "p: $1"; }
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  args=()
  lock=$(ev 'p.npmLock.file or null' | jq -r '. // empty')
  if [ -n "$lock" ]; then
    mkdir "$tmp/npm"
    cp "$lock" "$tmp/npm/package-lock.json"
    args+=(-L "$tmp/npm/package-lock.json")
  fi
  if [ "$(ev 'p ? src')" = true ]; then
    src=$(nix build -f default.nix "$attr.src" --no-link --print-out-paths)
    # tarballs and prebuilt binaries carry no lockfile to scan
    if [ -d "$src" ]; then args+=("$src"); fi
  fi
  if [ ${#args[@]} -eq 0 ]; then echo '[]'; exit 0; fi
  rc=0
  osv-scanner scan source --format json "${args[@]}" >"$tmp/osv.json" || rc=$?
  case $rc in
  0 | 1) ;;
  128) echo '[]'; exit 0 ;;
  *) exit "$rc" ;;
  esac
  jq --arg tmp "$tmp/" --arg lock "$lock" '
    [.results[]? | .source.path as $path
     | (if ($path | startswith($tmp)) then $lock else ($path | sub("^/nix/store/[^/]+/"; "src/")) end) as $src
     | .packages[]? | .package as $p
     # nixpkgs supplies the Python dependencies, not the lockfile
     | select($p.ecosystem != "PyPI")
     | select(($p.ecosystem == "Go" and ($p.name == "stdlib" or $p.name == "toolchain")) | not)
     | .groups[]?
     | {key: (.ids | sort | join(",")), ids, package: $p.name, version: $p.version,
        ecosystem: $p.ecosystem, cvss: (.max_severity // ""), source: $src}]
    | unique_by([.key, .package, .version, .source])' "$tmp/osv.json"
  ;;
closure)
  out=$(nix build -f default.nix "$2" --no-link --print-out-paths | head -n 1)
  rc=0
  json=$(nixploit ${NIXPLOIT_CACHE_DIR:+--cache-dir "$NIXPLOIT_CACHE_DIR"} scan --json "$out") || rc=$?
  [ "$rc" -le 1 ] || exit "$rc" # 1 = findings
  # a dependency can appear once per derivation that builds it
  jq '[.affected[] | {key: .id, ids: [.id], package, version, ecosystem: "PyPI", cvss: (.cvss // "" | tostring), source: "closure"}] | unique' <<<"$json"
  ;;
shipped)
  # lockfiles also list dev, test and other-platform dependencies. nixpkgs embeds the crate list in Rust binaries and
  # npm packages install a node_modules; an ecosystem with neither in the output keeps its lockfile entries
  built=$(nix build -f default.nix "$2" --no-link --print-out-paths)
  mapfile -t outs <<<"$built"
  npm=$(find "${outs[@]}" -type f -path '*/node_modules/*' -name package.json \
    -exec jq -r 'select(type == "object" and .name and .version) | "\(.name)@\(.version)"' {} \; 2>/dev/null)
  crates=$(find "${outs[@]}" -type f -size +100k -exec sh -c 'rust-audit-info "$1" 2>/dev/null' _ {} \; |
    jq -r '.packages[] | select(.kind != "build") | "\(.name)@\(.version)"')
  jq --rawfile npm <(printf '%s' "$npm") --rawfile crates <(printf '%s' "$crates") '
    def set: split("\n") | map(select(. != "")) | INDEX(.);
    {npm: ($npm | set), "crates.io": ($crates | set)} as $have
    | map(($have[.ecosystem] // {}) as $e
      | if $e == {} then . elif $e["\(.package)@\(.version)"] then .source = "shipped" else empty end)
    | unique_by([.key, .package, .version, .source])' "$3"
  ;;
introduced)
  jq -s '(.[0] | map(.key)) as $old | .[1] | map(select(.key as $k | ($old | any(. == $k)) | not))' "$2" "$3"
  ;;
table)
  jq -r '"| Advisory | Package | Version | CVSS | Found in |", "| --- | --- | --- | --- | --- |",
    (.[] | "| \(.ids | map("[\(.)](https://osv.dev/vulnerability/\(.))") | join(" ")) | `\(.package)` | \(.version) | \(.cvss) | `\(.source)` |")' "$2"
  ;;
*)
  echo "usage: scripts/vulns.sh scan <attr> | closure <attr> | shipped <attr> <scan.json> | introduced <old.json> <new.json> | table <file.json>" >&2
  exit 2
  ;;
esac
