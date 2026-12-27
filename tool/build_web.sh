#!/usr/bin/env bash
# Compila a versão web e marca o service worker com a identificação do build.
#
#   tool/build_web.sh [pasta de saída] [opções do flutter build web…]
set -euo pipefail

output=${1:-build/web}
shift || true
flutter build web --release --no-web-resources-cdn --web-content-hash \
  --no-wasm-dry-run --output "$output" "$@"

build_id=$(cat "$output"/precache_manifest.json "$output"/index.html \
  "$output"/start.js "$output"/sw.js "$output"/flutter_bootstrap.js \
  | sha256sum | cut -c1-16)
sed -i.bak "s/__BUILD_ID__/$build_id/" "$output/sw.js"
# O service worker próprio substitui o do Flutter, que foi descontinuado.
rm -f "$output/sw.js.bak" "$output/flutter_service_worker.js"
echo "Build $build_id em $output"
