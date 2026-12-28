<!-- markframe:start -->
<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="./brand/readme/hero.svg"/><source media="(prefers-color-scheme: light)" srcset="./brand/readme/hero-light.svg"/><img src="./brand/readme/hero.svg" width="100%" alt="TIDED — tided.io public preview site"/></picture>
</p>

<p align="center">
  <a href="https://tided.io"><picture><source media="(prefers-color-scheme: dark)" srcset="./brand/readme/nav-live-site.svg"/><source media="(prefers-color-scheme: light)" srcset="./brand/readme/nav-live-site-light.svg"/><img src="./brand/readme/nav-live-site.svg" alt="Live Site"/></picture></a>&nbsp;
  <a href="https://tided.io/open-source"><picture><source media="(prefers-color-scheme: dark)" srcset="./brand/readme/nav-open-source.svg"/><source media="(prefers-color-scheme: light)" srcset="./brand/readme/nav-open-source-light.svg"/><img src="./brand/readme/nav-open-source.svg" alt="Open Source"/></picture></a>&nbsp;
  <a href="https://tided.io/map"><picture><source media="(prefers-color-scheme: dark)" srcset="./brand/readme/nav-visual-map.svg"/><source media="(prefers-color-scheme: light)" srcset="./brand/readme/nav-visual-map-light.svg"/><img src="./brand/readme/nav-visual-map.svg" alt="Visual Map"/></picture></a>&nbsp;
  <a href="https://tided.io/bot"><picture><source media="(prefers-color-scheme: dark)" srcset="./brand/readme/nav-crawler-notice.svg"/><source media="(prefers-color-scheme: light)" srcset="./brand/readme/nav-crawler-notice-light.svg"/><img src="./brand/readme/nav-crawler-notice.svg" alt="Crawler Notice"/></picture></a>&nbsp;
  <a href="https://github.com/tided-io"><picture><source media="(prefers-color-scheme: dark)" srcset="./brand/readme/nav-github-org.svg"/><source media="(prefers-color-scheme: light)" srcset="./brand/readme/nav-github-org-light.svg"/><img src="./brand/readme/nav-github-org.svg" alt="GitHub Org"/></picture></a>
</p>

<p align="center">
  <a href="./index.html"><picture><source media="(prefers-color-scheme: dark)" srcset="./brand/readme/card-landing.svg"/><source media="(prefers-color-scheme: light)" srcset="./brand/readme/card-landing-light.svg"/><img src="./brand/readme/card-landing.svg" width="48.8%" alt="index.html"/></picture></a>&nbsp;
  <a href="./bot/index.html"><picture><source media="(prefers-color-scheme: dark)" srcset="./brand/readme/card-bot.svg"/><source media="(prefers-color-scheme: light)" srcset="./brand/readme/card-bot-light.svg"/><img src="./brand/readme/card-bot.svg" width="48.8%" alt="bot/index.html"/></picture></a>
</p>

---
<!-- markframe:end -->

Landing page for TIDED: a knowledge engine you run on your own machine, keeping declared sources
current and serving exact, bounded reads over MCP.

<!-- markframe:block:preview-notice:start -->
<p align="center">
  <a href="https://tided.io">
    <picture><source media="(prefers-color-scheme: dark)" srcset="./brand/readme/callout-preview-notice.svg"/><source media="(prefers-color-scheme: light)" srcset="./brand/readme/callout-preview-notice-light.svg"/><img src="./brand/readme/callout-preview-notice.svg" width="100%" alt="NOTE: Open-source engine is live on GitHub (Apache-2.0) — the paid plans are not on sale yet"/></picture>
  </a>
</p>
<!-- markframe:block:preview-notice:end -->

Static HTML, served by GitHub Pages at https://tided.io. No build step: edit the pages, review
on a branch, and merge to `main`.

Every page carries the same header, and every page but the full-window map carries the same
footer. The open-source pages (`open-source/`, `map/` and `bot/`) carry the same strip under the
header, so a visitor can reach every part of the site from any page. That markup is repeated in
each page between the `site-header`, `os-strip` and `site-footer` comment markers and styled by
`assets/site.css`, which keeps the header and the strip on screen while a page scrolls.
`assets/site.js` keeps one colour theme across the pages and marks the section being read. After
changing any of it, or adding a page, run the check:

```sh
sh hack/check.sh
```

It fails when a page is not listed in the script, when a page's copy of a shared block differs
from the others or leads somewhere else, when a block marks the wrong link as the current page,
when a page does not load the shared stylesheet and script, or when a local link in quotes names
a file or a section that does not exist. `sh hack/check_test.sh` proves the check itself: it
breaks a copy of the site one way at a time and expects each broken copy to be refused.

<!-- markframe:block:sec-routes:start -->
<a id="published-routes"></a>
<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="./brand/readme/section-sec-routes.svg"/><source media="(prefers-color-scheme: light)" srcset="./brand/readme/section-sec-routes-light.svg"/><img src="./brand/readme/section-sec-routes.svg" width="100%" alt="01 -- Published Routes &amp; Assets"/></picture>
</p>
<!-- markframe:block:sec-routes:end -->

<!-- markframe:block:routes-spec:start -->
<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="./brand/readme/table-routes-spec.svg"/><source media="(prefers-color-scheme: light)" srcset="./brand/readme/table-routes-spec-light.svg"/><img src="./brand/readme/table-routes-spec.svg" width="100%" alt="TABLE 1 — PUBLISHED STATIC ROUTES &amp; ASSETS SERVED BY GITHUB PAGES"/></picture>
</p>
<!-- markframe:block:routes-spec:end -->

---

<div align="center">

<sub>Visual modules rendered with [markframe](https://github.com/grassclaw/markframe)</sub>

</div>
