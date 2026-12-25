#!/usr/bin/env bash
# Check the Mach-O file before upload. The macOS tests load it.
set -euo pipefail

header=$(/usr/lib/llvm-18/bin/llvm-objdump --macho --private-headers "$1")
grep -Eq 'MH_MAGIC_64 +ARM64 ' <<< "$header"
grep -Eq 'minos +11\.0(\.0)?$' <<< "$header"
grep -Fq '/opt/homebrew/opt/libheif/lib/libheif.1.dylib' <<< "$header"
grep -Fq 'CoreGraphics.framework/' <<< "$header"
/usr/lib/llvm-18/bin/llvm-nm --defined-only --extern-only "$1" | grep -E " _$2$"
