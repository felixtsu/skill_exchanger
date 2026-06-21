#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${SUPABASE_URL:-}" || -z "${SUPABASE_ANON_KEY:-}" ]]; then
  echo "SUPABASE_URL and SUPABASE_ANON_KEY must be set." >&2
  exit 1
fi

flutter build web --release \
  --base-href=/ \
  --pwa-strategy=none \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY"

cp vercel.static.json build/web/vercel.json

echo "Built build/web for Vercel static deploy."
echo "Deploy with: vercel deploy build/web --prod"
