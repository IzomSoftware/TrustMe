#!/bin/sh
set -eu

DOMAIN=""
INSTALL_DIR=""
RELOAD_CMD=""
ECC=""
MODE=""

usage() {
    echo "Usage: $0 --self-signed|--acme -d DOMAIN -o DIR [-r CMD] [--ecc]" >&2
    exit 1
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --domain|-d)       DOMAIN="$2"; shift 2 ;;
        --install-dir|-o)  INSTALL_DIR="$2"; shift 2 ;;
        --reload|-r)       RELOAD_CMD="$2"; shift 2 ;;
        --ecc)             ECC="--ecc"; shift ;;
        --self-signed)     MODE="self"; shift ;;
        --acme)            MODE="acme"; shift ;;
        *)                 usage ;;
    esac
done

[ -n "$MODE" ] && [ -n "$DOMAIN" ] && [ -n "$INSTALL_DIR" ] || usage

mkdir -p "$INSTALL_DIR"

if [ "$MODE" = "self" ]; then
    openssl req -x509 -nodes -newkey rsa:4096 \
        -keyout "$INSTALL_DIR/key.pem" \
        -out "$INSTALL_DIR/fullchain.pem" \
        -days 365 -subj "/CN=$DOMAIN"
    [ -n "$RELOAD_CMD" ] && sh -c "$RELOAD_CMD"
else
    ACME="/root/.acme.sh/acme.sh"
    [ -f "$ACME" ] || curl -fsSL https://get.acme.sh | sh

    "$ACME" --issue -d "$DOMAIN" --standalone --server letsencrypt $ECC
    "$ACME" --install-cert -d "$DOMAIN" $ECC \
        --key-file "$INSTALL_DIR/key.pem" \
        --fullchain-file "$INSTALL_DIR/fullchain.pem" \
        --force \
        ${RELOAD_CMD:+--reloadcmd "$RELOAD_CMD"}
fi

echo "Done."