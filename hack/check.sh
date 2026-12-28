#!/bin/sh
# check.sh: the one gate for this site. It needs a POSIX shell and the standard Unix tools.
#
#   sh hack/check.sh
#
# The pages are static files with no build step, so nothing renders the site header, the
# open-source strip and the footer from one source. This script keeps them the same. It fails when
#   - an .html file is not listed below: a new page is added here, and the rules then hold for it;
#   - a listed page's copy of a shared block is missing, reads differently from the other pages'
#     copies or has a link that leads somewhere else, or a page carries a block it is not listed with;
#   - a block marks no link, more than one link or the wrong link as the current page, or marks one
#     in words the pages do not use for it (the stylesheet draws every aria-current as the current page);
#   - a page does not load the shared stylesheet and script, or its <main> has no id="main" for the
#     skip link;
#   - a redirect does not name the page it opens;
#   - a local link in quotes, or the section it names, does not exist. That covers href and src
#     attributes, ./ and ../ paths in the pages' scripts, and the address a redirect opens.
# Shared blocks are compared whole. Everything else is read without the page's comments, so markup
# that is commented out does not count.
# hack/check_test.sh proves each of these by breaking a copy of the site.
set -eu
cd "$(dirname "$0")/.."

# Every page, the link its header marks as current, the link its strip marks as current ("-" when
# the page has no strip), and whether it carries the footer. Links are written as the home page
# writes them, from the site root.
PAGES='index.html|./|-|yes
compare/index.html|./compare/|-|yes
open-source/index.html|./open-source/|./open-source/|yes
map/index.html|./open-source/|./map/|no
bot/index.html|./open-source/|./bot/|yes'
# Pages that only send the visitor on. They carry no header; their links are still checked.
REDIRECTS='open-source/architecture/index.html'

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail=0
bad() { printf 'check: %s\n' "$*" >&2; fail=1; }

# place(dir, link), for awk: where a local LINK on a page in the folder DIR leads, written from the
# site root. The home page's "./" and a sub-page's "../" then read the same, and a "./" that leads
# a sub-page back to itself does not. A query or a section stays as it is written.
PLACE='
  function place(dir, link,    path, n, i, k, step, kept, out) {
    if (link ~ /^([A-Za-z]+:|#)/) return link
    path = link; sub(/[?#].*/, "", path)
    n = split(path ~ /^\// ? "." path : dir "/" path, step, "/")
    for (i = 1; i <= n; i++) {
      if (step[i] == ".") continue
      if (step[i] == "..") { if (k > 0) k--; continue }
      kept[++k] = step[i]
    }
    out = "."
    for (i = 1; i <= k; i++) out = out "/" kept[i]
    return out substr(link, length(path) + 1)
  }'

# raw FILE NAME prints the lines between <!-- NAME:start --> and <!-- NAME:end -->, with every link
# written as the place it leads to.
raw() {
  awk -v s="<!-- ${2}:start -->" -v e="<!-- ${2}:end -->" -v dir="$(dirname "$1")" "$PLACE"'
    function placed(line,    out) {
      while (match(line, /href="[^"]*"/)) {
        out = out substr(line, 1, RSTART + 5) place(dir, substr(line, RSTART + 6, RLENGTH - 7)) "\""
        line = substr(line, RSTART + RLENGTH)
      }
      return out line
    }
    index($0, e) { on = 0 }
    on { print placed($0) }
    index($0, s) { on = 1 }' "$1"
}
# block FILE NAME is raw without the one thing that differs by page: which link is current.
block() { raw "$1" "$2" | sed -e 's# aria-current="[a-z]*"##g'; }

# same FILE NAME REFERENCE fails when FILE's block is missing or differs from REFERENCE's.
same() {
  block "$3" "$2" > "$tmp/ref"
  block "$1" "$2" > "$tmp/got"
  if [ ! -s "$tmp/got" ]; then bad "$1 has no $2 block"; return; fi
  if ! cmp -s "$tmp/ref" "$tmp/got"; then
    bad "$1: the $2 block differs from the one in $3"
    diff "$tmp/ref" "$tmp/got" | cut -c1-160 | sed 's/^/    /' >&2 || true
  fi
}

# none FILE NAME fails when FILE carries a block it is not listed with, which nothing would compare.
none() {
  if grep -q -F "<!-- ${2}:start -->" "$1"; then
    bad "$1 carries the $2 block, which hack/check.sh does not list for it"
  fi
}

# live FILE prints FILE without its comments.
live() {
  awk '{
    line = $0; out = ""
    while (line != "") {
      if (inside) {
        i = index(line, "-->")
        if (i == 0) break
        line = substr(line, i + 3); inside = 0
      } else {
        i = index(line, "<!--")
        if (i == 0) { out = out line; break }
        out = out substr(line, 1, i - 1); line = substr(line, i + 4); inside = 1
      }
    }
    print out }' "$1"
}

# current FILE NAME HREF fails unless the block marks exactly one link as current, the one to HREF.
current() {
  raw "$1" "$2" > "$tmp/raw"
  grep -o -E '<a [^>]*aria-current="(page|true)"[^>]*>' "$tmp/raw" > "$tmp/cur" || true
  n=$(grep -c '' "$tmp/cur" || true)
  all=$(grep -o 'aria-current' "$tmp/raw" | grep -c '' || true)
  [ "$all" = "$n" ] || bad "$1: the $2 block has an aria-current that is neither \"page\" nor \"true\""
  if [ "$n" != 1 ]; then bad "$1: the $2 block marks $n links as current, expected 1"; return; fi
  grep -q -F "href=\"$3\"" "$tmp/cur" ||
    bad "$1: the $2 block marks the wrong link as current, expected $3"
}

# Every HTML file is a listed page or a listed redirect. $tmp/live holds each one without comments.
find . -type f ! -path './.git/*' > "$tmp/files"
sed -n 's#^\./\(.*\.html\)$#\1#p' "$tmp/files" | sort > "$tmp/found"
while IFS= read -r f; do
  listed=no
  case "
$PAGES
" in *"
$f|"*) listed=yes ;; esac
  for r in $REDIRECTS; do [ "$r" = "$f" ] && listed=yes; done
  [ "$listed" = yes ] || bad "$f is not listed in hack/check.sh, so nothing checks its header"
  mkdir -p "$tmp/live/$(dirname "$f")"
  live "$f" > "$tmp/live/$f"
done < "$tmp/found"

printf '%s\n' "$PAGES" > "$tmp/pages"
while IFS='|' read -r f hcur scur foot; do
  if [ ! -f "$f" ]; then bad "$f is listed in hack/check.sh but is not in the site"; continue; fi
  same "$f" site-header index.html
  current "$f" site-header "$hcur"
  if [ "$scur" != - ]; then
    same "$f" os-strip open-source/index.html
    current "$f" os-strip "$scur"
  else
    none "$f" os-strip
  fi
  if [ "$foot" = yes ]; then same "$f" site-footer index.html; else none "$f" site-footer; fi
  page=$tmp/live/$f
  grep -q -E '<link rel="stylesheet" href="(\.\./)*assets/site\.css"[^>]*>' "$page" ||
    bad "$f does not load assets/site.css"
  grep -q -E '<script src="(\.\./)*assets/site\.js"></script>' "$page" ||
    bad "$f does not load assets/site.js"
  grep -q -E '<main([[:space:]][^>]*)?[[:space:]]id="main"' "$page" ||
    bad "$f has no <main id=\"main\"> for the skip link"
done < "$tmp/pages"

# A redirect names the page it opens in a refresh tag, in the form the link check below reads.
for r in $REDIRECTS; do
  if [ ! -f "$r" ]; then bad "$r is listed in hack/check.sh but is not in the site"; continue; fi
  grep -q -E '<meta http-equiv="refresh" content="[0-9]+;url=[^"]+"' "$tmp/live/$r" ||
    bad "$r has no refresh tag that names the page it opens"
done

# Every local link leads to a file of the site, and a link to a section finds that id in the page.
# Links are read from href and src attributes in either kind of quotes, from a redirect's refresh
# tag, and from quoted ./ and ../ paths in the pages' scripts. A link built from a template (${...})
# is left to the data it reads. Files are looked up in the list, letter case included, because the
# web server tells upper from lower case and a Mac does not.
while IFS= read -r f; do
  page=$tmp/live/$f
  {
    grep -o -E "(href|src)=(\"[^\"]*\"|'[^']*')" "$page" | sed -E "s/^(href|src)=//; s/^[\"']//; s/[\"']\$//"
    grep -o -E '<meta http-equiv="refresh" content="[^"]*url=[^"]*"' "$page" | sed -E 's/^.*url=//; s/"$//'
    grep -o -E "['\"]\.\.?/[^'\"]*['\"]" "$page" | sed -E "s/^['\"]//; s/['\"]\$//"
  } | sort -u | awk -v self="$f" -v dir="$(dirname "$f")" "$PLACE"'
    /^$/ || /^(https?|mailto|data):/ || /\$\{/ { next }
    { path = $0; sub(/[?#].*/, "", path); print (path == "" ? "./" self : place(dir, path)) "|" $0 }
  ' > "$tmp/links"
  while IFS='|' read -r target link; do
    if [ -d "$target" ]; then target=${target%/}/index.html; fi
    if ! grep -q -x -F -- "$target" "$tmp/files"; then bad "$f: link $link has no file ($target)"; continue; fi
    case $link in *'#'?*) frag=${link#*#} ;; *) continue ;; esac
    case $frag in
      *[!A-Za-z0-9_-]*) bad "$f: link $link names a section this check cannot look up"; continue ;;
    esac
    grep -q -s -E "(^|[[:space:]])id=[\"']${frag}[\"']" "$tmp/live/$target" ||
      bad "$f: link $link has no id=\"$frag\" in $target"
  done < "$tmp/links"
done < "$tmp/found"

if [ "$fail" -ne 0 ]; then
  echo 'check: FAILED' >&2
  exit 1
fi
echo 'check: clean'
