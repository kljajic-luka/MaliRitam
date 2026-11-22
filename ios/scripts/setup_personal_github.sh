#!/usr/bin/env bash
set -euo pipefail

# Mali Ritam — Jednokratno bezbedno povezivanje sa ličnim GitHub nalogom (kljajic-luka)
# Radi iz BILO KOG foldera na Mac-u, ne dira poslovni nalog (luka-hireai) i može se
# bezbedno pokrenuti više puta (idempotentno).

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

PERSONAL_USER="kljajic-luka"
PERSONAL_EMAIL="luka.kljajic.21@singimail.rs"
REPO_NAME="mali-ritam-ios"
REPO_SLUG="$PERSONAL_USER/$REPO_NAME"
SSH_ALIAS="github-personal"
SSH_KEY_PRIV="$HOME/.ssh/id_ed25519"
SSH_KEY_PUB="$HOME/.ssh/id_ed25519.pub"
REMOTE_URL="git@$SSH_ALIAS:$REPO_SLUG.git"

echo "================================================================"
echo " Mali Ritam — Povezivanje sa ličnim GitHub-om ($REPO_SLUG)"
echo "================================================================"
echo " Projekat: $REPO_ROOT"
echo ""

# 1. Lokalni potpis samo za ovaj projekat (--local ne dira globalna podešavanja)
echo "==> [1/6] Podešavam lokalni git potpis i SSH adresu samo za ovaj projekat..."
git -C "$REPO_ROOT" config --local user.name "$PERSONAL_USER"
git -C "$REPO_ROOT" config --local user.email "$PERSONAL_EMAIL"
if git -C "$REPO_ROOT" remote get-url origin >/dev/null 2>&1; then
  git -C "$REPO_ROOT" remote set-url origin "$REMOTE_URL"
else
  git -C "$REPO_ROOT" remote add origin "$REMOTE_URL"
fi
echo "    OK: git autor ($PERSONAL_USER <$PERSONAL_EMAIL>) + origin ($REMOTE_URL)"

# 2. SSH nadimak ~/.ssh/config (ne dira poslovni github-hireai)
echo "==> [2/6] Proveravam ~/.ssh/config za lični SSH nadimak ($SSH_ALIAS)..."
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
touch "$HOME/.ssh/config"
chmod 600 "$HOME/.ssh/config"

if ! grep -qE "^Host[[:space:]]+$SSH_ALIAS([[:space:]]|\$)" "$HOME/.ssh/config"; then
  {
    echo ""
    echo "# Lični Student nalog ($PERSONAL_USER) za Mali Ritam"
    echo "Host $SSH_ALIAS"
    echo "  HostName github.com"
    echo "  User git"
    echo "  IdentityFile $SSH_KEY_PRIV"
    echo "  IdentitiesOnly yes"
  } >> "$HOME/.ssh/config"
  echo "    Dodat Host $SSH_ALIAS u ~/.ssh/config"
else
  echo "    OK: Host $SSH_ALIAS već postoji u ~/.ssh/config"
fi

# 3. Pametna izolacija u ~/.zshrc (poslovni gh ostaje globalan, u ovom folderu i preko ghp radi lični)
echo "==> [3/6] Podešavam ~/.zshrc (poslovni gh ostaje globalan svuda van ovog projekta)..."
touch "$HOME/.zshrc"
MARKER_START="# >>> mali-ritam personal gh >>>"
MARKER_END="# <<< mali-ritam personal gh <<<"

if ! grep -Fq "$MARKER_START" "$HOME/.zshrc"; then
  {
    echo ""
    echo "$MARKER_START"
    echo "# Van foldera mali-ritam: gh uvek koristi tvoj poslovni nalog."
    echo "# Unutar foldera mali-ritam: gh automatski koristi lični nalog ($PERSONAL_USER)."
    echo "# Iz bilo kog foldera: koristi \`ghp\` za lični nalog ($PERSONAL_USER)."
    echo "gh() {"
    echo "  if [[ \"\$PWD\" == \"$REPO_ROOT\" || \"\$PWD\" == \"$REPO_ROOT/\"* ]] && [[ \"\${1:-}\" != \"auth\" ]]; then"
    echo "    GH_TOKEN=\"\$(command gh auth token --user $PERSONAL_USER)\" command gh \"\$@\""
    echo "  else"
    echo "    command gh \"\$@\""
    echo "  fi"
    echo "}"
    echo "ghp() {"
    echo "  GH_TOKEN=\"\$(command gh auth token --user $PERSONAL_USER)\" command gh \"\$@\""
    echo "}"
    echo "$MARKER_END"
  } >> "$HOME/.zshrc"
  echo "    Dodate funkcije \`gh\` (pametno po folderu) i \`ghp\` (uvek lični) u ~/.zshrc"
else
  echo "    OK: ~/.zshrc već ima podešavanje za $PERSONAL_USER"
fi

# 4. Provera da li je lični nalog sačuvan u gh Keychain-u i da li radi lični SSH ključ
echo "==> [4/6] Proveravam prijavu za $PERSONAL_USER (gh + SSH)..."
PERSONAL_TOKEN="$(command gh auth token --user "$PERSONAL_USER" 2>/dev/null || true)"
if [[ -z "$PERSONAL_TOKEN" ]]; then
  echo "    Nalog $PERSONAL_USER još nije prijavljen u gh. Pokrećem prijavu..."
  ACTIVE_WORK_USER="$(command gh api user -q .login 2>/dev/null || true)"
  command gh auth login -h github.com -p ssh
  if [[ -n "$ACTIVE_WORK_USER" && "$ACTIVE_WORK_USER" != "$PERSONAL_USER" ]]; then
    command gh auth switch --user "$ACTIVE_WORK_USER" >/dev/null 2>&1 || true
  fi
  PERSONAL_TOKEN="$(command gh auth token --user "$PERSONAL_USER")"
fi

SSH_CHECK="$(ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new -T "git@$SSH_ALIAS" 2>&1 || true)"
if ! echo "$SSH_CHECK" | grep -q "Hi $PERSONAL_USER!"; then
  echo ""
  echo "PAŽNJA: Tvoj lični SSH ključ još nije dodat na GitHub nalog '$PERSONAL_USER'."
  if [[ -f "$SSH_KEY_PUB" ]]; then
    pbcopy < "$SSH_KEY_PUB"
    echo "-> Već sam ti kopirao javni ključ ($SSH_KEY_PUB) u clipboard!"
  fi
  echo "-> Uradi samo ovo (30 sekundi):"
  echo "   1. Otvori https://github.com/settings/ssh/new (ulogovan kao $PERSONAL_USER)"
  echo "   2. Upisi naslov npr. 'MacBook Personal' i nalepi ključ (Cmd+V)"
  echo "   3. Klikni 'Add SSH key'"
  echo "   4. Ponovo pokreni ovu istu komandu: bash $REPO_ROOT/ios/scripts/setup_personal_github.sh"
  exit 1
fi
echo "    OK: SSH ključ potvrđen kao $PERSONAL_USER"

# Helper za lične gh pozive unutar ove skripte
gh_personal() {
  GH_TOKEN="$PERSONAL_TOKEN" command gh "$@"
}

# 5. Kreiranje privatnog repozitorijuma i slanje čiste grane main
echo "==> [5/6] Pravim privatni repozitorijum $REPO_SLUG (ako ne postoji) i šaljem kod..."
if gh_personal repo view "$REPO_SLUG" >/dev/null 2>&1; then
  echo "    OK: Repozitorijum $REPO_SLUG već postoji na GitHub-u."
else
  gh_personal repo create "$REPO_SLUG" \
    --private \
    --description "Mali Ritam / Little Rhythm — privatna iOS beležnica za prvu godinu bebe"
  echo "    Napravljen privatni repozitorijum $REPO_SLUG."
fi

git -C "$REPO_ROOT" push -u origin main
echo "    OK: Zaključana iOS grana main poslata na $REPO_SLUG."

# 6. Automatsko podešavanje pravila spajanja, oznaka (labels), bezbednosti i zaštite grane main
echo "==> [6/6] Podešavam pravila kvaliteta, oznake i zaštitu grane main na GitHub-u..."

gh_personal api -X PATCH "repos/$REPO_SLUG" \
  -f allow_squash_merge=true \
  -f allow_merge_commit=false \
  -f allow_rebase_merge=false \
  -f delete_branch_on_merge=true \
  -f squash_merge_commit_title="PR_TITLE" \
  -f squash_merge_commit_message="PR_BODY" >/dev/null
echo "    OK: Uključen Squash & Merge + automatsko brisanje starih radnih grana."

create_label() {
  local name="$1" color="$2" desc="$3"
  gh_personal label create "$name" --repo "$REPO_SLUG" --color "$color" --description "$desc" --force >/dev/null
}

create_label "bug"              "d73a4a" "Greška u aplikaciji"
create_label "beta-feedback"    "1d76db" "Anonimni utisak mame ili testera"
create_label "clinical-copy"    "0e8a16" "Pedijatrijski i jezički pregled"
create_label "privacy-security" "b60205" "Privatnost i bezbednost podataka"
create_label "docs"             "0075ca" "Dokumentacija i Glavni kompas"
create_label "parking-v1.1"     "5319e7" "Ideja za buduću Pro verziju 1.1"
create_label "parking-v2.0"     "c5def5" "Ideja za buduću verziju 2.0"
create_label "P0-blokira-test"  "b60205" "Hitno: blokira test sa mamama"
create_label "P1-pre-objave"    "d93f0b" "Rešiti pre javne objave 1.0"
create_label "P2-kasnije"       "ededed" "Može posle verzije 1.0"
echo "    OK: Svih 10 standardnih oznaka (Labels) podešeno."

# Uključi privatnu prijavu bezbednosnih propusta (SECURITY.md)
gh_personal api -X PUT "repos/$REPO_SLUG/private-vulnerability-reporting" >/dev/null 2>&1 || true

# Pokušaj uključivanje zaštite glavne grane main (besplatno uz GitHub Pro / Student paket)
if gh_personal api -X PUT "repos/$REPO_SLUG/branches/main/protection" \
  --input - >/dev/null 2>&1 <<'JSON'
{
  "required_status_checks": {
    "strict": true,
    "contexts": [
      "1. Brza provera: Jezik, pravila i higijena (Linux · 20s)"
    ]
  },
  "enforce_admins": false,
  "required_pull_request_reviews": {
    "dismiss_stale_reviews": false,
    "require_code_owner_reviews": false,
    "required_approving_review_count": 0
  },
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
JSON
then
  echo "    OK: Uključena zaštita grane main (obavezan PR + zelena brza provera + bez brisanja istorije)."
else
  echo "    Napomena: Zaštitu grane main uključi ručno pod Settings -> Branches (ako Student Pro još nije aktivan na ovom repou)."
fi

# Uključi Secret Scanning & Push Protection ako API dozvoli
gh_personal api -X PATCH "repos/$REPO_SLUG" \
  --input - >/dev/null 2>&1 <<'JSON' || true
{
  "security_and_analysis": {
    "secret_scanning": { "status": "enabled" },
    "secret_scanning_push_protection": { "status": "enabled" }
  }
}
JSON

echo ""
echo "================================================================"
echo " SVE JE ZAVRŠENO I POVEZANO!"
echo "================================================================"
echo " Privatni repo:  https://github.com/$REPO_SLUG"
echo " Provere (CI):   https://github.com/$REPO_SLUG/actions"
echo " Poslovni gh:    NEPROMENJEN van foldera $REPO_ROOT"
echo ""
echo " Ako želiš odmah da aktiviraš \`gh\` / \`ghp\` u ovom otvorenom prozoru:"
echo "   source ~/.zshrc"
echo "================================================================"
