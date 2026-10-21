#!/usr/bin/env bash
# certbot deploy hook: nginx keeps the old cert in memory until reloaded.
# Scoped to home-med.uz so other renewals are unaffected.
set -euo pipefail
case "${RENEWED_LINEAGE:-}" in
    */home-med.uz) nginx -t && systemctl reload nginx ;;
esac
