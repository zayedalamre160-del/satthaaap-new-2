#!/usr/bin/env bash
set -euo pipefail

# ------------------------------------------------------------
# Discovery Towing - Phase 1 Supabase deployment helper
# ------------------------------------------------------------
# Required environment variables:
#   SUPABASE_ACCESS_TOKEN
#   SUPABASE_PROJECT_REF
#   SUPABASE_DB_PASSWORD
#   SUPABASE_URL
#   SUPABASE_ANON_KEY
#   SERVICE_ROLE_KEY
#   FCM_SERVICE_ACCOUNT_JSON
#
# Example:
#   chmod +x scripts/deploy_phase1_supabase.sh
#   SUPABASE_PROJECT_REF=yourref ./scripts/deploy_phase1_supabase.sh
# ------------------------------------------------------------

: "${SUPABASE_ACCESS_TOKEN:?Missing SUPABASE_ACCESS_TOKEN}"
: "${SUPABASE_PROJECT_REF:?Missing SUPABASE_PROJECT_REF}"
: "${SUPABASE_DB_PASSWORD:?Missing SUPABASE_DB_PASSWORD}"
: "${SUPABASE_URL:?Missing SUPABASE_URL}"
: "${SUPABASE_ANON_KEY:?Missing SUPABASE_ANON_KEY}"
: "${SERVICE_ROLE_KEY:?Missing SERVICE_ROLE_KEY}"
: "${FCM_SERVICE_ACCOUNT_JSON:?Missing FCM_SERVICE_ACCOUNT_JSON}"

if ! command -v supabase >/dev/null 2>&1; then
  echo "Supabase CLI is not installed."
  echo "Install: brew install supabase/tap/supabase  OR  npm i -g supabase"
  exit 1
fi

export SUPABASE_ACCESS_TOKEN

echo "Linking project..."
supabase link --project-ref "$SUPABASE_PROJECT_REF" --password "$SUPABASE_DB_PASSWORD"

echo "Applying SQL hardening..."
supabase db query < database/2026_06_29_phase1_security_hardening.sql

echo "Setting Edge Function secrets..."
supabase secrets set \
  SUPABASE_URL="$SUPABASE_URL" \
  SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY" \
  SERVICE_ROLE_KEY="$SERVICE_ROLE_KEY" \
  FCM_SERVICE_ACCOUNT_JSON="$FCM_SERVICE_ACCOUNT_JSON"

echo "Deploying Edge Functions..."
supabase functions deploy dispatch-trip-notification
supabase functions deploy delete-account

echo "Done."
