#!/bin/sh
# check_test.sh: proves hack/check.sh. It copies the site to a temporary folder, breaks the copy
# in one way at a time and expects the check to refuse each broken copy with the right complaint.
# A few harmless changes have to pass. It needs a POSIX shell and the standard Unix tools.
#
#   sh hack/check_test.sh
set -eu
cd "$(dirname "$0")/.."
src=$(pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail=0
site=$tmp/site

# fresh makes a new copy of the site (everything except the hidden folders).
fresh() {
  rm -rf "$site"
  mkdir "$site"
  for e in "$src"/*; do cp -R "$e" "$site/"; done
}

# edit FILE EXPRESSION applies a sed expression to FILE in the copy. An expression that changes
# nothing is a failure of this test, so a case cannot pass by breaking nothing.
edit() {
  sed "$2" "$site/$1" > "$tmp/edited"
  if cmp -s "$tmp/edited" "$site/$1"; then
    echo "FAIL $name: the edit changed nothing in $1" >&2
    fail=1
  fi
  cp "$tmp/edited" "$site/$1"
}

# refuses COMPLAINT expects the check to fail on the copy and to say COMPLAINT.
refuses() {
  if out=$(sh "$site/hack/check.sh" 2>&1); then
    echo "FAIL $name: the check passed a broken site" >&2
    fail=1
  elif ! printf '%s\n' "$out" | grep -q -F -- "$1"; then
    echo "FAIL $name: the check failed without saying: $1" >&2
    printf '%s\n' "$out" | sed 's/^/    /' >&2
    fail=1
  else
    echo "ok   $name"
  fi
}

# accepts expects the check to pass the copy.
accepts() {
  if out=$(sh "$site/hack/check.sh" 2>&1); then
    echo "ok   $name"
  else
    echo "FAIL $name: the check refused it" >&2
    printf '%s\n' "$out" | sed 's/^/    /' >&2
    fail=1
  fi
}

# Sites that have to pass.

name='the untouched site'
fresh
accepts

name='a link with a query to a page that exists'
fresh
edit index.html 's#<a href="compare/">Compare the plans#<a href="compare/?tier=premium">Compare the plans#'
accepts

name='a link to a folder without the closing slash'
fresh
edit index.html 's#<a href="compare/">Compare the plans#<a href="compare">Compare the plans#'
accepts

name='a link to the site root'
fresh
edit index.html 's#<a href="compare/">Compare the plans#<a href="/">Compare the plans#'
accepts

name='two links of a shared block on one line'
fresh
for page in index compare/index open-source/index map/index bot/index; do
  edit "$page.html" '/site-header:start/,/site-header:end/{
/>Product<\/a>$/{
N
s/\n *//
}
}'
done
accepts

name='a broken link that is commented out'
fresh
edit bot/index.html 's#<main id="main">#&<!-- <a href="../nowhere/">Nowhere</a> -->#'
accepts

# Sites that have to be refused: the shared blocks.

name='a header link renamed on one page'
fresh
edit map/index.html 's#<a href="../compare/">Compare plans</a>#<a href="../compare/">Plans</a>#'
refuses 'map/index.html: the site-header block differs'

name='a strip link dropped on one page'
fresh
edit bot/index.html 's#<a href="../open-source/\#agents">Agents</a>##'
refuses 'bot/index.html: the os-strip block differs'

name='a home link on a sub-page written as the home page writes it'
fresh
edit bot/index.html 's#<a href="../">Product</a>#<a href="./">Product</a>#'
refuses 'bot/index.html: the site-header block differs'

name='a home link that leads elsewhere, with ../ in its query'
fresh
edit bot/index.html 's#<a href="../">Product</a>#<a href="../compare/?from=/../../">Product</a>#'
refuses 'bot/index.html: the site-header block differs'

name='the home page header pasted into a sub-page'
fresh
sed -n '/<!-- site-header:start -->/,/<!-- site-header:end -->/p' "$site/index.html" > "$tmp/home-header"
edit map/index.html "/<!-- site-header:start -->/,/<!-- site-header:end -->/{
/<!-- site-header:start -->/r $tmp/home-header
d
}"
refuses 'map/index.html: the site-header block differs'

name='a footer link renamed on one page'
fresh
edit compare/index.html 's#<a href="../compare/">Compare plans</a>#<a href="../compare/">Compare tiers</a>#'
refuses 'compare/index.html: the site-footer block differs'

name='a page with no header at all'
fresh
edit bot/index.html 's#<!-- site-header:start -->#<!-- header -->#'
refuses 'bot/index.html has no site-header block'

name='a strip on a page listed without one'
fresh
sed -n '/<!-- os-strip:start -->/,/<!-- os-strip:end -->/p' "$site/bot/index.html" > "$tmp/strip"
edit compare/index.html "/<!-- site-header:end -->/r $tmp/strip"
refuses 'compare/index.html carries the os-strip block'

name='a footer on a page listed without one'
fresh
sed -n '/<!-- site-footer:start -->/,/<!-- site-footer:end -->/p' "$site/bot/index.html" > "$tmp/footer"
edit map/index.html "/<!-- os-strip:end -->/r $tmp/footer"
refuses 'map/index.html carries the site-footer block'

name='two links marked current'
fresh
edit bot/index.html 's#<a href="../">Product</a>#<a href="../" aria-current="page">Product</a>#'
refuses 'bot/index.html: the site-header block marks 2 links as current'

name='no link marked current'
fresh
edit compare/index.html 's#<a href="../compare/" aria-current="page">Compare plans</a>#<a href="../compare/">Compare plans</a>#'
refuses 'compare/index.html: the site-header block marks 0 links as current'

name='a mark that says the link is not current'
fresh
edit compare/index.html 's#<a href="../compare/" aria-current="page">Compare plans</a>#<a href="../compare/" aria-current="false">Compare plans</a>#'
refuses 'compare/index.html: the site-header block marks 0 links as current'

name='a second link marked in words the pages do not use'
fresh
edit bot/index.html 's#<a href="../compare/">Compare plans</a>#<a href="../compare/" aria-current="location">Compare plans</a>#'
refuses 'bot/index.html: the site-header block has an aria-current that is neither "page" nor "true"'

name='two links marked current on one line'
fresh
edit bot/index.html 's#<a href="../open-source/" aria-current="true">Open source</a>#&<a href="../compare/" aria-current="page">Compare plans</a>#'
refuses 'bot/index.html: the site-header block marks 2 links as current'

name='the wrong link marked current'
fresh
edit compare/index.html 's#<a href="../compare/" aria-current="page">Compare plans</a>#<a href="../compare/">Compare plans</a>#'
edit compare/index.html 's#<a href="../">Product</a>#<a href="../" aria-current="page">Product</a>#'
refuses 'compare/index.html: the site-header block marks the wrong link as current, expected ./compare/'

name='the home page marking a link other than its own'
fresh
edit index.html '/site-header:start/,/site-header:end/s#<a href="./" aria-current="page">Product</a>#<a href="./">Product</a>#'
edit index.html '/site-header:start/,/site-header:end/s#<a href="./compare/">Compare plans</a>#<a href="./compare/" aria-current="page">Compare plans</a>#'
refuses 'index.html: the site-header block marks the wrong link as current, expected ./'

name='the wrong strip link marked current'
fresh
edit map/index.html 's#<a href="../map/" aria-current="page">Visual map</a>#<a href="../map/">Visual map</a>#'
edit map/index.html 's#<a href="../bot/">Crawler notice</a>#<a href="../bot/" aria-current="page">Crawler notice</a>#'
refuses 'map/index.html: the os-strip block marks the wrong link as current, expected ./map/'

name='the shared stylesheet not loaded'
fresh
edit bot/index.html 's#<link rel="stylesheet" href="../assets/site.css">##'
refuses 'bot/index.html does not load assets/site.css'

name='the shared stylesheet loaded from another site'
fresh
edit bot/index.html 's#<link rel="stylesheet" href="../assets/site.css">#<link rel="stylesheet" href="https://example.org/assets/site.css">#'
refuses 'bot/index.html does not load assets/site.css'

name='the shared stylesheet commented out'
fresh
edit bot/index.html 's#<link rel="stylesheet" href="../assets/site.css">#<!-- & -->#'
refuses 'bot/index.html does not load assets/site.css'

name='the shared script commented out over three lines'
fresh
edit bot/index.html 's#<script src="../assets/site.js"></script>#<!--\
&\
-->#'
refuses 'bot/index.html does not load assets/site.js'

name='the shared script not loaded'
fresh
edit bot/index.html 's#<script src="../assets/site.js"></script>##'
refuses 'bot/index.html does not load assets/site.js'

name='no target for the skip link'
fresh
edit bot/index.html 's#<main id="main">#<main>#'
refuses 'bot/index.html has no <main id="main">'

name='the target for the skip link on another element'
fresh
edit bot/index.html 's#<main id="main">#<main><p id="main"></p>#'
refuses 'bot/index.html has no <main id="main">'

# Sites that have to be refused: links.

name='a link to a page that does not exist'
fresh
edit index.html 's#<a href="compare/">Compare the plans#<a href="compair/">Compare the plans#'
refuses 'index.html: link compair/ has no file'

name='the same in single quotes'
fresh
edit index.html "s#<a href=\"compare/\">Compare the plans#<a href='compair/'>Compare the plans#"
refuses 'index.html: link compair/ has no file'

name='the same with a query'
fresh
edit index.html 's#<a href="compare/">Compare the plans#<a href="compair/?tier=premium">Compare the plans#'
refuses 'index.html: link compair/?tier=premium has no file (./compair/)'

name='a link with its last letter missing'
fresh
edit index.html 's#<a href="compare/">Compare the plans#<a href="compar">Compare the plans#'
refuses 'index.html: link compar has no file (./compar)'

name='a link in the wrong letter case'
fresh
edit index.html 's#<a href="compare/">Compare the plans#<a href="Compare/">Compare the plans#'
refuses 'index.html: link Compare/ has no file (./Compare/'

name='a link from the site root to a file that does not exist'
fresh
edit map/index.html 's#href="/brand/favicon.ico"#href="/brand/favicom.ico"#'
refuses 'map/index.html: link /brand/favicom.ico has no file'

name='a link that climbs above the site root to a page that does not exist'
fresh
edit index.html 's#<a href="compare/">Compare the plans#<a href="../compair/">Compare the plans#'
refuses 'index.html: link ../compair/ has no file (./compair/)'

name='an image that does not exist'
fresh
edit index.html 's#<main id="main">#&<img src="brand/missing.svg" alt="">#'
refuses 'index.html: link brand/missing.svg has no file'

name='a link to a section whose name the check cannot look up'
fresh
edit index.html 's#<a href="compare/">Compare the plans#<a href="compare/\#a.b">Compare the plans#'
refuses 'index.html: link compare/#a.b names a section this check cannot look up'

name='a link to a section that does not exist'
fresh
edit open-source/index.html 's#<section id="agents">#<section id="agentz">#'
refuses 'link ../open-source/#agents has no id="agents"'

name='a link to a section of the same page that does not exist'
fresh
edit index.html 's#href="\#example"#href="\#exampel"#'
refuses 'index.html: link #exampel has no id="exampel"'

name='a link to a section that is commented out'
fresh
edit open-source/index.html 's#<section id="quickstart">#<!-- & -->#'
refuses 'has no id="quickstart" in ./open-source/index.html'

name='an id inside another attribute does not count as the section'
fresh
edit open-source/index.html 's#<section id="agents">#<section data-id="agents">#'
refuses 'link ../open-source/#agents has no id="agents"'

name='a broken link in a page script'
fresh
edit compare/index.html 's#"Pricing", "\.\./\#pricing"#"Pricing", "../\#pricinq"#'
refuses 'compare/index.html: link ../#pricinq has no id="pricinq"'

name='a redirect that opens a page that does not exist'
fresh
edit open-source/architecture/index.html 's#content="0;url=../\#architecture"#content="0;url=../nowhere/\#architecture"#'
refuses 'open-source/architecture/index.html: link ../nowhere/#architecture has no file'

name='a redirect that opens a section that does not exist'
fresh
edit open-source/architecture/index.html 's#content="0;url=../\#architecture"#content="0;url=../\#architectura"#'
refuses 'open-source/architecture/index.html: link ../#architectura has no id="architectura"'

name='a redirect whose refresh tag names no page'
fresh
edit open-source/architecture/index.html 's#content="0;url=../\#architecture"#content="0"#'
refuses 'open-source/architecture/index.html has no refresh tag that names the page it opens'

name='a redirect without a refresh tag'
fresh
edit open-source/architecture/index.html 's#<meta http-equiv="refresh"[^>]*>##'
refuses 'open-source/architecture/index.html has no refresh tag'

name='a broken link on a redirect page'
fresh
edit open-source/architecture/index.html 's#<a id="to" href="../\#architecture">#<a id="to" href="../\#architectura">#'
refuses 'open-source/architecture/index.html: link ../#architectura has no id="architectura"'

# Sites that have to be refused: the list of pages.

name='a page added without being listed'
fresh
mkdir "$site/pricing"
cp "$site/bot/index.html" "$site/pricing/index.html"
refuses 'pricing/index.html is not listed in hack/check.sh'

name='a listed page removed'
fresh
rm "$site/bot/index.html"
refuses 'bot/index.html is listed in hack/check.sh but is not in the site'

name='a listed redirect removed'
fresh
rm "$site/open-source/architecture/index.html"
refuses 'open-source/architecture/index.html is listed in hack/check.sh but is not in the site'

if [ "$fail" -ne 0 ]; then
  echo 'check_test: FAILED' >&2
  exit 1
fi
echo 'check_test: harmless changes pass and every broken copy was refused'
