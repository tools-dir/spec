# Issue #5: Navigation, landing page, and link handling

Issue: https://github.com/tools-dir/spec/issues/5 (part of #3)

## Decisions

- **Nav:** `[[menu.main]]` lists Specification, FAQ, Projects, Validation scripts and a
  GitHub icon. The logo is the org's folder-tools icon (Material Icon Theme, MIT, taken
  from the `@iconify-json/material-icon-theme` npm package). PNG and ICO favicons are
  rendered from the SVG.
- **Landing page:** `layouts/home.html` plus the `home-hero` partial. The hero's headline
  and summary are read from the top of `README.md`, and the version badge from
  `spec.md`, so nothing is duplicated in config. The rendered README starts at its first
  `##`. Buttons: Read the specification, Projects using it, GitHub.
- **Links:** the theme's hook already resolved `/spec.md` and `../spec.md`, but sent
  `site/README.md` to a 404. The override resolves every relative link to a repository
  path from the file it is written in. It links to the site page built from that file,
  else a static file, else the file on GitHub. Folders resolve to their `README.md`.
  Paths that climb out of the repo, absolute URLs, `mailto:` and `#` links are left
  alone. Tested with a scratch page covering each case.
- **Anchors:** Hugo's default GitHub-style IDs already match GitHub's for every spec
  heading. The TOC on the spec page comes from the theme.
- **Edit links:** the theme's automatic edit URL is wrong for mounted files, so each
  page sets `editURL` in its cascade block.
- **Link check:** `site/check-links.sh` builds under the baseURL sub-path and runs
  `lychee --offline --include-fragments --index-files index.html`. `--index-files` is
  needed, or fragments on `/dir/` URLs are reported as missing. Confirmed that it catches
  a missing page and a missing fragment. Wiring it into CI belongs to #6.
- **Footer:** copyright line with a link to the MIT license.

## Tasks

- [x] Nav menu, logo, favicons, web manifest
- [x] Hero landing page
- [x] Link render-hook
- [x] Edit-this-page links
- [x] Site description and footer
- [x] Link-check script; 0 errors on the built site
- [x] Screenshots checked: light, dark, mobile
