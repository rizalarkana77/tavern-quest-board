#!/usr/bin/env bash
# Deploy Tavern Quest Board ke Onyx testnet + uji alur quest end-to-end.
# Prasyarat: kedua key sudah terisi GNOT testnet dari faucet
# (https://faucet.gno.land — butuh captcha browser, 1x per alamat cukup).
set -euo pipefail

export PATH="$HOME/.gno/bin:$PATH"
export GNOROOT="${GNOROOT:-$HOME/workspace/tools/gno-src}"

PROJ="$HOME/workspace/hackathons/gnome-tavern"
HOME_DIR="$PROJ/.gnokey-home"
PW=$(cat "$HOME_DIR/password.txt")
REMOTE="http://127.0.0.1:26657"  # via scripts/rpc-forwarder.py (gnokey tidak bisa TLS langsung ke Onyx dari VM ini; forwarder meneruskan ke https://rpc.onyx.testnets.gno.land:443 lewat egress proxy)
CHAINID="onyx-1"
PKG="gno.land/r/g1crdspgq7fctwk7aer7nwdyhtv9el9cqc9xffw5/tavernquestboard"
GIVER="tavern-questgiver"
CLAIMER="tavern-claimer"
GIVER_ADDR="g1crdspgq7fctwk7aer7nwdyhtv9el9cqc9xffw5"
CLAIMER_ADDR="g1lp5qjk60ysdgampph8x3ef6d58grftvngd5tvq"
LOG="$PROJ/deploy-test.log"
: > "$LOG"

run() { echo "+ $*" | tee -a "$LOG"; printf '%s\n' "$PW" | "$@" 2>&1 | tee -a "$LOG"; }

echo "== Saldo awal ==" | tee -a "$LOG"
gnokey query bank/balances/$GIVER_ADDR -remote "$REMOTE" 2>&1 | tee -a "$LOG" || true
gnokey query bank/balances/$CLAIMER_ADDR -remote "$REMOTE" 2>&1 | tee -a "$LOG" || true

echo "== Deploy realm (addpkg) ==" | tee -a "$LOG"
cd "$PROJ/tavernquestboard"
run gnokey maketx addpkg -home "$HOME_DIR" -insecure-password-stdin \
  -pkgpath "$PKG" -pkgdir . \
  -gas-fee 30000ugnot -gas-wanted 25000000 \
  -chainid "$CHAINID" -remote "$REMOTE" -broadcast "$GIVER"

echo "== PostQuest (escrow 1000000ugnot = 1 GNOT) ==" | tee -a "$LOG"
run gnokey maketx call -home "$HOME_DIR" -insecure-password-stdin \
  -pkgpath "$PKG" -func PostQuest \
  -args "Bersihkan gudang tavern" -args "Sapu lantai gudang dan rapikan tong bir sebelum jamuan gnome." \
  -send "1000000ugnot" \
  -gas-fee 20000ugnot -gas-wanted 10000000 \
  -chainid "$CHAINID" -remote "$REMOTE" -broadcast "$GIVER"

echo "== TakeQuest #1 (claimer) ==" | tee -a "$LOG"
run gnokey maketx call -home "$HOME_DIR" -insecure-password-stdin \
  -pkgpath "$PKG" -func TakeQuest -args 1 \
  -gas-fee 20000ugnot -gas-wanted 10000000 \
  -chainid "$CHAINID" -remote "$REMOTE" -broadcast "$CLAIMER"

echo "== SubmitProof #1 (claimer) ==" | tee -a "$LOG"
run gnokey maketx call -home "$HOME_DIR" -insecure-password-stdin \
  -pkgpath "$PKG" -func SubmitProof -args 1 -args "https://example.com/bukti-gudang-bersih" \
  -gas-fee 20000ugnot -gas-wanted 10000000 \
  -chainid "$CHAINID" -remote "$REMOTE" -broadcast "$CLAIMER"

echo "== ApproveQuest #1 (giver) — reward cair ke claimer ==" | tee -a "$LOG"
run gnokey maketx call -home "$HOME_DIR" -insecure-password-stdin \
  -pkgpath "$PKG" -func ApproveQuest -args 1 \
  -gas-fee 20000ugnot -gas-wanted 10000000 \
  -chainid "$CHAINID" -remote "$REMOTE" -broadcast "$GIVER"

echo "== Saldo akhir ==" | tee -a "$LOG"
gnokey query bank/balances/$GIVER_ADDR -remote "$REMOTE" 2>&1 | tee -a "$LOG" || true
gnokey query bank/balances/$CLAIMER_ADDR -remote "$REMOTE" 2>&1 | tee -a "$LOG" || true

echo "== Render papan quest ==" | tee -a "$LOG"
gnokey query vm/qrender -data "$PKG:" -remote "$REMOTE" 2>&1 | tee -a "$LOG" || true

echo "SELESAI. Log: $LOG"
