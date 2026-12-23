#!/bin/sh
# A real folder on a real disk. After building: sh test/e2e.sh
set -u
here=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/marrow-e2e.XXXXXX") || exit 1
trap 'chmod -R u+rwX "$T"; rm -rf "$T"' EXIT
NO_COLOR=1
export NO_COLOR
pass=0
fail=0
# want <exit code> <text it has to say, or nothing> <what> <arguments...>
want() {
  code=$1 say=$2 what=$3
  shift 3
  "$here/marrow" "$@" > "$T/out" 2>&1
  got=$?
  if [ "$got" = "$code" ] && { [ -z "$say" ] || grep -qF -- "$say" "$T/out"; }; then pass=$((pass + 1)); else
    fail=$((fail + 1))
    printf 'FAIL  %s: exit %s, wanted %s and "%s"\n' "$what" "$got" "$code" "$say"
    sed 's/^/      /' "$T/out" | head -20
  fi
}
hash_of() { shasum -a 256 | cut -c1-64; }

w=$T/wiki
mkdir -p "$w/notes/deep" "$w/sources" "$w/.git" "$w/drafts"
"$here/marrow" --start > "$w/marrow.txt"
for n in one two deep/three; do
  printf -- '---\ntitle: %s\ncreated: 2026-12-01\nupdated: 2026-12-02\ntype: concept\ntags: [ink]\nsources: [sources/a.md]\n---\n\n[[one]] [[two]] [[three]]\n' "$n" > "$w/notes/$n.md"
done
printf 'What it said.\n' > "$T/body"
printf -- '---\nsource_url: https://example.com\nsha256: %s\n---\nWhat it said.\n' "$(hash_of < "$T/body")" > "$w/sources/a.md"
printf '# Index\n\n- [[notes/one]]\n- [[notes/two]]\n- [[notes/deep/three]]\n' > "$w/index.md"
printf 'made [[notes/gone]]\n' > "$w/log.md"
printf '[[nowhere]]\n' > "$w/.git/x.md"

want 0 "nothing to fix" "a good folder" "$w"
want 0 "1 of 1 source still as filed" "it says what it checked" "$w"
want 0 '"status":"clean"' "the same for a program" --json "$w"
if (cd "$w" && "$here/marrow" > "$T/out" 2>&1); then pass=$((pass + 1)); else
  fail=$((fail + 1))
  echo "FAIL  the folder it is in"
fi

printf '[[nowhere]]\n' > "$w/drafts/x.md"
want 1 "drafts/x.md:1   nowhere" "a broken link" "$w"
printf '\nskip drafts\n' >> "$w/marrow.txt"
want 0 "nothing to fix" "a folder to leave alone" "$w"

ln -s /etc "$w/notes/etc"
ln -s "$w/notes" "$w/notes/deep/round"
want 0 "nothing to fix" "links to other folders are not followed" "$w"

"$here/marrow" --json "$w" > "$T/known" 2>&1
printf 'What it never said.\n' >> "$w/sources/a.md"
want 1 "Evidence that is not what was filed: 1" "changed evidence" "$w"
want 1 "to fix" "changed evidence is new" --known "$T/known" "$w"
"$here/marrow" --json "$w" > "$T/known2" 2>&1
want 0 "1 thing known from before" "changed evidence is known" --known "$T/known2" "$w"

cp "$w/marrow.txt" "$T/rules"
printf 'pages drafts\n' > "$w/marrow.txt"
want 1 "Evidence that is not what was filed: 1" "rules from another place win" --rules "$T/rules" "$w"

want 2 "there is no folder" "no such folder" --rules "$T/rules" "$T/nothing"
want 2 "I cannot read" "no rules" "$w/notes"
printf 'pages notes nothere\n' > "$T/bad"
want 2 "names the folder nothere" "a folder in the rules that is not there" --rules "$T/bad" "$w"
printf 'colour red\n' > "$T/bad"
want 2 'line 1 of' "rules it cannot read" --rules "$T/bad" "$w"
want 2 'line 1 of' "a known list it cannot read" --rules "$T/rules" --known "$T/bad" "$w"
want 2 "needs a file" "rules without a file" --rules
want 2 "I do not know" "an unknown word" --fix "$w"
want 0 "keeps a folder of linked notes honest" "help" --help
chmod 000 "$w/notes/two.md"
want 2 "I cannot read notes/two.md" "a page it may not read" --rules "$T/rules" "$w"
want 2 '"status":"unsure"' "the same for a program" --json --rules "$T/rules" "$w"
chmod 644 "$w/notes/two.md"

echo "$pass passed, $fail failed"
[ "$fail" = 0 ]
