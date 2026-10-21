#!/usr/bin/env bash
#
# Deploy the home-med.uz website to the server. Run from your Mac:
#
#     bash deploy.sh              # sync code, build, restart the site
#     bash deploy.sh --status     # change nothing, just report
#     bash deploy.sh --logs       # tail the site journal
#     bash deploy.sh --cert       # issue/renew the TLS cert (DNS must point here)
#
# Same box as the klinika API (api.rentoni.uz on :8090). Everything here is
# namespaced to home-med-web: its own /opt dir, unit, port (3000) and vhost.
#
set -euo pipefail

SERVER_IP=45.130.148.130
SERVER_USER=root
APP_DIR=/opt/home-med-web
APP_PORT=3000
DOMAIN=home-med.uz
SERVICE=home-med-web
TMP_TAR=/tmp/home-med-web-deploy.tar.gz

# Guard: rsync --delete is pointed at APP_DIR.
case "$APP_DIR" in
    */home-med-web) ;;
    *) echo "REFUSING: APP_DIR ($APP_DIR) is not a home-med-web directory" >&2; exit 1 ;;
esac

say()  { printf '\n\033[1;36m=== %s\033[0m\n' "$*"; }
ok()   { printf '  \033[0;32m✓\033[0m %s\n' "$*"; }
die()  { printf '\n\033[0;31m✗ %s\033[0m\n' "$*" >&2; exit 1; }

cd "$(dirname "$0")"

MODE=sync
case "${1:-}" in
    --status) MODE=status ;;
    --logs)   MODE=logs ;;
    --cert)   MODE=cert ;;
    "")       MODE=sync ;;
    *)        die "unknown option: $1" ;;
esac

SSH_OPTS=(-o StrictHostKeyChecking=accept-new -o ConnectTimeout=15)
SSH=(ssh "${SSH_OPTS[@]}")
SCP=(scp "${SSH_OPTS[@]}")

# Root password: .deploy-pass here, else the backend's (gitignored, never
# packed). Without either, falls back to SSH key auth.
if [[ -z "${SSHPASS:-}" ]]; then
    for f in .deploy-pass ../klinika-backend/.deploy-pass; do
        [[ -f $f ]] && { SSHPASS="$(<"$f")"; export SSHPASS; break; }
    done
fi
if [[ -n "${SSHPASS:-}" ]]; then
    command -v sshpass >/dev/null || die "sshpass not installed: brew install hudochenkov/sshpass/sshpass"
    SSH=(sshpass -e ssh "${SSH_OPTS[@]}")
    SCP=(sshpass -e scp "${SSH_OPTS[@]}")
fi

# ── read-only modes ──────────────────────────────────────────────────────────
if [[ $MODE == status ]]; then
    say "home-med-web status"
    "${SSH[@]}" "$SERVER_USER@$SERVER_IP" "systemctl is-active $SERVICE; curl -sS -m 5 -o /dev/null -w '  local: %{http_code}\n' http://127.0.0.1:$APP_PORT/"
    curl -sS -m 10 -o /dev/null -w "  public: %{http_code}\n" "https://$DOMAIN/" || echo "  public: FAILED"
    exit 0
fi

if [[ $MODE == logs ]]; then
    "${SSH[@]}" "$SERVER_USER@$SERVER_IP" "journalctl -u $SERVICE -n 80 --no-pager"
    exit 0
fi

if [[ $MODE == cert ]]; then
    say "Issuing certificate for $DOMAIN + www.$DOMAIN"
    # certonly --webroot, never --nginx, so certbot never rewrites vhosts.
    # The HTTP vhost installed by a normal deploy already serves the challenge.
    "${SSH[@]}" "$SERVER_USER@$SERVER_IP" \
        "certbot certonly --webroot -w /var/www/html -d $DOMAIN -d www.$DOMAIN \
         --non-interactive --agree-tos --register-unsafely-without-email --keep-until-expiring"
    ok "certificate present — now run: bash deploy.sh"
    exit 0
fi

# ── pack ─────────────────────────────────────────────────────────────────────
say "Packing"
COPYFILE_DISABLE=1 tar --no-xattrs \
    --exclude='.git' --exclude='node_modules' --exclude='.next' --exclude='out' \
    --exclude='.env*' --exclude='.deploy-pass' --exclude='._*' --exclude='.DS_Store' \
    --exclude='*.log' --exclude='*.tsbuildinfo' \
    -czf "$TMP_TAR" .
ok "$(du -h "$TMP_TAR" | cut -f1) archive"

say "Uploading to $SERVER_IP"
"${SSH[@]}" "$SERVER_USER@$SERVER_IP" "mkdir -p $APP_DIR"
"${SCP[@]}" -q "$TMP_TAR" "$SERVER_USER@$SERVER_IP:$TMP_TAR"
ok "code uploaded"

# ── remote ───────────────────────────────────────────────────────────────────
say "Deploying"
"${SSH[@]}" "$SERVER_USER@$SERVER_IP" \
    "APP_DIR=$APP_DIR APP_PORT=$APP_PORT DOMAIN=$DOMAIN SERVICE=$SERVICE TMP_TAR=$TMP_TAR bash -s" <<'REMOTE'
set -euo pipefail
STAGE=/tmp/home-med-web-stage
case "$APP_DIR" in */home-med-web) ;; *) echo "refusing: bad APP_DIR"; exit 1 ;; esac

# Next 16 needs Node >= 20.9; Ubuntu 24.04 ships 18.
if ! node -v 2>/dev/null | grep -qE '^v(2[2-9]|[3-9][0-9])\.'; then
    echo "  installing Node 22"
    curl -fsSL https://deb.nodesource.com/setup_22.x | bash - >/dev/null
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq nodejs >/dev/null
fi
echo "  ✓ node $(node -v)"

rm -rf "$STAGE" && mkdir -p "$STAGE"
tar -xzf "$TMP_TAR" -C "$STAGE"
rsync -a --delete --exclude='node_modules' --exclude='.next' "$STAGE"/ "$APP_DIR"/
rm -rf "$STAGE" "$TMP_TAR"
echo "  ✓ code synced"

cd "$APP_DIR"
npm ci --no-audit --no-fund --loglevel=error
# Build before restarting, so a broken build leaves the old site running.
npm run build >/tmp/home-med-web-build.log 2>&1 || {
    echo "  ✗ build failed — not restarting"; tail -30 /tmp/home-med-web-build.log; exit 1; }
# output: "standalone" -- server.js does not serve .next/static or public
# itself; they have to sit next to it.
rm -rf .next/standalone/.next/static .next/standalone/public
cp -R .next/static .next/standalone/.next/static
[[ -d public ]] && cp -R public .next/standalone/public
echo "  ✓ build ok"

cp deploy/${SERVICE}.service /etc/systemd/system/${SERVICE}.service
systemctl daemon-reload
systemctl enable --quiet ${SERVICE} 2>/dev/null || true

# HTTPS vhost once the cert exists; until then an HTTP vhost that serves the
# site and the ACME challenge, so `deploy.sh --cert` can run.
mkdir -p /var/www/html
if [[ -d /etc/letsencrypt/live/${DOMAIN} ]]; then
    cp deploy/${DOMAIN}.conf /etc/nginx/sites-available/${DOMAIN}.conf
    rm -f /etc/nginx/sites-enabled/${DOMAIN}.http.conf
    ln -sf /etc/nginx/sites-available/${DOMAIN}.conf /etc/nginx/sites-enabled/${DOMAIN}.conf
else
    cp deploy/${DOMAIN}.http.conf /etc/nginx/sites-available/${DOMAIN}.http.conf
    ln -sf /etc/nginx/sites-available/${DOMAIN}.http.conf /etc/nginx/sites-enabled/${DOMAIN}.http.conf
    echo "  ! no cert for ${DOMAIN} yet — HTTP only; point DNS here, then: bash deploy.sh --cert"
fi
nginx -t >/dev/null 2>&1 && systemctl reload nginx && echo "  ✓ nginx vhost installed + reloaded" \
    || { echo "  ✗ nginx config test FAILED — not reloading"; nginx -t; exit 1; }

install -m 755 deploy/certbot-home-med-reload.sh \
    /etc/letsencrypt/renewal-hooks/deploy/home-med-reload-nginx.sh

systemctl restart ${SERVICE}
for i in $(seq 1 30); do
    if curl -fsS -m 2 -o /dev/null "http://127.0.0.1:${APP_PORT}/" 2>/dev/null; then
        echo "  ✓ site up (${i}s)"; break
    fi
    if ! systemctl is-active --quiet ${SERVICE}; then
        journalctl -u ${SERVICE} -n 40 --no-pager; exit 1
    fi
    [[ $i -eq 30 ]] && { echo "  ✗ timed out"; journalctl -u ${SERVICE} -n 40 --no-pager; exit 1; }
    sleep 1
done
REMOTE

rm -f "$TMP_TAR"
say "Done"
