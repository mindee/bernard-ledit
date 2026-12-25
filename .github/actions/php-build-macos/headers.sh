#!/usr/bin/env bash
# Use the macOS Zend headers for the target. The host still needs Linux headers.
set -euo pipefail

version=$1
repo="shivammathur/php/php/$version"
case "$version" in
  8.2) digest=40714e625b09e77de77840c9fdef51511890706b6ee9aca5e903701bfc863fdf ;;
  8.3) digest=cf087884e5cbc35d7c8996cdf13a691d6ff4a98f7c36139ded4f3c6e7bb380fb ;;
  8.4) digest=6c5ac378ee0dbabd56e02fcb91e008658ff57a5196d48732ff5eff16cc4775cc ;;
  8.5) digest=4914ce621becd4691eac4b7b2ecfa2c3d3d4f72b3f6632d39066e6682eb6aaef ;;
  8.6)
    repo=shivammathur/php/php
    digest=ef1c4a9ed94905369b643ff3788b8b2d2d9596e8f1117bd4ab6b3940a3840539
    ;;
  *) echo "Unsupported PHP version $version" >&2; exit 1 ;;
esac

dir="$RUNNER_TEMP/php-$version"
mkdir -p "$dir"
token=$(curl -fsSL "https://ghcr.io/token?scope=repository:$repo:pull" | jq -er .token)
curl -fsSL --retry 3 -H "Authorization: Bearer $token" \
  "https://ghcr.io/v2/$repo/blobs/sha256:$digest" -o "$dir/bottle.tar.gz"
echo "$digest  $dir/bottle.tar.gz" | sha256sum -c -
tar -xf "$dir/bottle.tar.gz" -C "$dir" --strip-components=3 --wildcards '*/include/php/*'

cat > "$dir/php-config" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [ "${TARGET:-}" = aarch64-apple-darwin ] && [ "$1" = --includes ]; then
  root="$(dirname "$0")/php"
  printf '%s' "-I$root -I$root/main -I$root/TSRM -I$root/Zend -I$root/ext -I$root/ext/date/lib"
else
  exec php-config "$@"
fi
EOF
chmod +x "$dir/php-config"
