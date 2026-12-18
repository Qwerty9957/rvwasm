#!/bin/sh
# Make the static hosting output for Vercel (or any static host) from a dist, following
# docs/static-hosting.md. Unlike a bare `tools/static-site.sh DIST OUT`, this also puts the
# landing page (site/) at / and leaves the machine at /dev.html for the /desktop route
# configured in vercel.json.
#
#   tools/vercel-build.sh [DIST [OUT]]
#
# DIST default ./dist; OUT default ./public (the outputDirectory in vercel.json).
# Extra options are passed to tools/static-site.sh through RV_STATIC_SITE_ARGS, e.g.
# RV_STATIC_SITE_ARGS="--copy".
set -eu

S="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
DIST="${1:-${RV_DIST:-$S/dist}}"
OUT="${2:-${RV_STATIC_OUT:-$S/public}}"

case "$OUT" in
	/*) ;;
	*) OUT="$S/$OUT" ;;
esac

if [ -e "$OUT" ] && [ -n "$(ls -A "$OUT" 2>/dev/null)" ]; then
	echo "vercel-build: $OUT exists and is not empty; remove it first" >&2
	exit 1
fi

# shellcheck disable=SC2086
"$S/tools/static-site.sh" "$DIST" "$OUT" ${RV_STATIC_SITE_ARGS:-}

# static-site.sh puts the machine at / (index.html = dev.html). The public site's layout is
# the landing page at / and the machine at /desktop (rewritten to /dev.html by vercel.json).
# Remove index.html first: static-site.sh hard links it to dev.html (and DIST/www/dev.html),
# so copying the landing page over it in place would overwrite the machine page too.
rm -f "$OUT/index.html"
cp -R "$S/site/." "$OUT/"

# Cloudflare Pages (and Netlify) serve pretty URLs: /foo.html redirects to /foo, so rewrite
# targets ending in .html redirect instead of serving. Give /desktop a real desktop.html and
# let clean URLs serve both pages; only trailing-slash canonicalisation is needed. Vercel
# still routes /desktop to /dev.html through vercel.json.
cp "$OUT/dev.html" "$OUT/desktop.html"

# Rewrites for Cloudflare Pages/Netlify style hosts as well; Vercel uses vercel.json.
cat > "$OUT/_redirects" <<'EOF'
/desktop/ /desktop 302
/probe/ /probe 302
EOF

echo "vercel-build: ready: $OUT"
