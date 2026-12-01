#!/usr/bin/env bash
# Signs the packages of this checkout's HEAD and publishes them on gh-pages (README, "Signing").
# Run by .github/workflows/sign.yml, in the `sign` environment, after its reviewer approved.
#
#   STORE_KEY=<64 hex digits> SIGNER=<the signer program> sign/publish.sh
#
# The key is only ever in memory and in a file under /dev/shm that is gone before anything is
# pushed. Nothing is published unless the app's own verifier read the signed index back, every
# listed file matched its sha256, and the key is the one the app trusts.
set -euo pipefail
: "${SIGNER:?the signer program}"
days=${DAYS:-30} base=${BASE:-https://scouren.github.io/schemify-index} remote=${REMOTE:-origin}
die() { echo "sign: $*" >&2; exit 1; }
[[ "$days" =~ ^[0-9]+$ ]] && [ "$days" -ge 1 ] && [ "$days" -le 60 ] || die "DAYS is 1 to 60"
STORE_KEY=$(printf %s "${STORE_KEY:-}" | tr -d '[:space:]')
[[ "$STORE_KEY" =~ ^[0-9a-f]{64}$ ]] || die "the STORE_KEY secret is missing or is not 64 hex digits"
cd "$(git rev-parse --show-toplevel)"
work=$(mktemp -d)
key=$(mktemp -p /dev/shm)
trap 'rm -rf "$work" "$key"' EXIT
(umask 077; printf %s "$STORE_KEY" > "$key")
unset STORE_KEY
"$SIGNER" trusted "$key" 1 || die "nothing signed"

sha=$(git rev-parse HEAD)
mkdir "$work/repo"
git archive "$sha" | tar -x -C "$work/repo"
git fetch -q "$remote" gh-pages
# One above what is on the branch, not what a web cache still shows.
live=$(git show FETCH_HEAD:index | sed -n 's/^serial \([0-9][0-9]*\)$/\1/p' | head -n 1)
[ -n "$live" ] || die "gh-pages holds no index"
serial=$((live + 1)) published=$(date -u +%F) expires=$(date -u -d "+$days days" +%F)
"$SIGNER" index "$key" 1 "$work/repo" "$work/site" "$base" "$serial" "$published" "$expires"
rm -f "$key"

git worktree add -q --detach "$work/pages" FETCH_HEAD
trap 'git worktree remove --force "$work/pages" 2>/dev/null || true; rm -rf "$work" "$key"' EXIT
cp -R "$work/site/." "$work/pages/"  # old files stay: an app with the last index still finds them
git -C "$work/pages" add -A
git -C "$work/pages" -c user.name=schemify-index -c user.email=noreply@scouren.com \
  commit -q -m "Signed store index, serial $serial (key 1), from ${sha:0:7}"
# No force: if someone published meanwhile, this stops and the next run takes the next serial.
git -C "$work/pages" push -q "$remote" HEAD:refs/heads/gh-pages
echo "sign: published serial $serial, valid $published through $expires, from ${sha:0:7}"
