#!/usr/bin/env bash
set -euo pipefail

tools="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd -- "$tools/../../../.." && pwd)"
cache="$root/target/php-stub-tool"

mkdir -p "$cache"
if [[ "${1:-}" != --locked ]]; then
  # PHP code uses its own variables.
  # shellcheck disable=SC2016
  exec php -n -r '
$lock = fopen($argv[1], "c");
if ($lock === false || !flock($lock, LOCK_EX)) {
    fwrite(STDERR, "Cannot lock the stub generator cache.\n");
    exit(1);
}
$command = array_merge(["bash", $argv[2], "--locked"], array_slice($argv, 3));
$process = proc_open($command, [0 => STDIN, 1 => STDOUT, 2 => STDERR, 3 => $lock], $pipes);
if ($process === false) {
    fwrite(STDERR, "Cannot start the stub generator.\n");
    exit(1);
}
exit(proc_close($process));
' "$cache/lock" "$0" "$@"
fi
shift
extension="${1:?Usage: generate.sh EXTENSION OUTPUT}"
output="${2:?Usage: generate.sh EXTENSION OUTPUT}"

if command -v sha256sum >/dev/null; then
  hash=(sha256sum)
else
  hash=(shasum -a 256)
fi
fingerprint="$(
  { "${hash[@]}" "$tools/"*.patch "$tools/Cargo.lock" "$tools/generate.sh"
    rustc -vV
    php-config --version
    php-config --includes
  } | "${hash[@]}" | cut -d ' ' -f 1
)"
generator="$cache/install/bin/cargo-php"
work="$(mktemp -d "$cache/run.XXXXXX")"
trap 'rm -rf -- "$work"' EXIT

if [[ ! -x "$generator" || ! -f "$cache/fingerprint" || "$(cat "$cache/fingerprint")" != "$fingerprint" ]]; then
  fetch() {
    local crate="$1" checksum="$2" actual
    curl --fail --location --silent --show-error \
      "https://static.crates.io/crates/${crate%-*}/$crate.crate" -o "$work/$crate.crate"
    actual="$("${hash[@]}" "$work/$crate.crate" | cut -d ' ' -f 1)"
    if [[ "$actual" != "$checksum" ]]; then
      echo "Checksum mismatch for $crate.crate" >&2
      exit 1
    fi
    tar -xzf "$work/$crate.crate" -C "$work"
  }
  fetch cargo-php-0.2.1 756e642e0e50a78333d744a9d47fa8956aa621d3ef1b7916c4593d35a170ddd5
  fetch ext-php-rs-introspection-0.2.1 efa29f09b08e644d5dc1e76a318f758afc9dccbe92ccf84b4778e0433a78eecc
  patch --batch --fuzz=0 -d "$work/cargo-php-0.2.1" -p1 < "$tools/cargo-php.patch"
  patch --batch --fuzz=0 -d "$work/ext-php-rs-introspection-0.2.1" -p1 < "$tools/ext-php-rs-introspection.patch"
  cp "$tools/Cargo.lock" "$work/cargo-php-0.2.1/Cargo.lock"
  CARGO_TARGET_DIR="$cache/build" cargo install --locked --force \
    --path "$work/cargo-php-0.2.1" --root "$cache/install"
  printf '%s\n' "$fingerprint" > "$cache/fingerprint"
fi

"$generator" php stubs "$extension" -o "$work/stubs.php"
# The exception classes aren't #[php_class]es, so the generator doesn't see them (src/exceptions.rs).
{ echo; sed '1,/^$/d' "$tools/exceptions.stubs.php"; } >> "$work/stubs.php"
# Names the release on the line after `<?php`, so a vendored copy can be checked against it.
version="$(php -n -d extension="$extension" -r 'echo phpversion("bernard_ledit");')"
sed "1s|$|\\
// bernard-ledit v$version|" "$work/stubs.php" > "$work/versioned.php"
mv "$work/versioned.php" "$work/stubs.php"
php -n -d error_reporting=-1 -d display_errors=stderr -l "$work/stubs.php"
php -n -d extension="$extension" "$tools/verify.php" snapshot > "$work/api.json"
php -n -d error_reporting=-1 "$tools/verify.php" check "$work/stubs.php" "$work/api.json"
mkdir -p "$(dirname -- "$output")"
cp "$work/stubs.php" "$output"
echo "Generated and checked $output"
