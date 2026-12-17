# Issue #4: Scaffold Hugo site

Issue: https://github.com/tools-dir/spec/issues/4 (part of #3)
Decision: https://github.com/tools-dir/spec/issues/3#issuecomment-7816223236

## Decisions

- The site lives in `site/` so the repository root stays uncluttered.
- Theme: Hextra v0.13.0, imported as a Hugo module (pinned in `site/go.mod`). It is not
  vendored or added as a git submodule. Building needs Go in addition to Hugo extended.
- Hugo is pinned to a minimum of 0.172.0 (`module.hugoVersion`). Tested with 0.172.3.
- Root markdown is mounted, not copied: `README.md` → home, `spec.md`, `faq.md`,
  `projects.md`, `scripts/README.md` → `/scripts/`.
- Titles, `linkTitle` and `weight` are set with `[[cascade]]` targets in `hugo.toml`, so
  the root files need no front matter.
- The theme prints `.Title` as the page H1. A heading render-hook override drops the
  markdown's own level-1 heading so it isn't shown twice. Titles are plain text, so the
  backticks around `.tools/` are lost in page headings.
- Search is disabled: Hextra fetches FlexSearch from jsDelivr at build time.
- `baseURL` is `https://tools-dir.github.io/spec/` until a custom domain is chosen (#7).

## Tasks

- [x] `site/hugo.toml`, `site/go.mod`, `site/go.sum`
- [x] Mounts for all existing pages
- [x] Titles and ordering via cascade
- [x] Heading render-hook (drop H1)
- [x] `.gitignore` for build output
- [x] `site/README.md` with local preview instructions; pointer from root README
- [x] Verify: `hugo --gc --minify` builds with no errors or warnings, and every page
      returns 200 under `hugo server`

## Left for later issues

- Navigation menu, landing page, `.md` link rewriting: #5
- GitHub Actions deploy and PR build check: #6
