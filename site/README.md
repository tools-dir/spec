# Website

The project website is a [Hugo](https://gohugo.io/) site using the
[Hextra](https://imfing.github.io/hextra/) theme.

The pages are not copied into this folder. `hugo.toml` mounts the markdown files from
the repository root (`README.md`, `spec.md`, `faq.md`, `projects.md`) and
`scripts/README.md` as site content. Edit those files, not anything here, to change
what the site says. They must keep rendering well on github.com too.

Page titles, short navigation names, ordering and "Edit this page" links are set in
the `[[cascade]]` blocks in `hugo.toml`, so the root markdown files need no front
matter. Each of those files starts with an `# H1` for github.com; the site drops it and
shows the configured title instead (see `layouts/_markup/render-heading.html`).

## How the markdown is adapted

The goal is that the same markdown reads well on github.com and on the site, with no
site-specific syntax in it.

- **Links** are written the GitHub way (`/spec.md`, `../spec.md#9-migration`,
  `site/README.md`). `layouts/_markup/render-link.html` resolves each one to a path in
  the repository. If a site page is built from that file, the link goes to the page.
  Otherwise it goes to the file on GitHub. A link to a folder counts as a link to its
  `README.md`.
- **Section anchors** use GitHub's style (`#5-tool-directory-names`), so links to spec
  sections work the same on both.
- **Home page:** `layouts/home.html` turns the top of `README.md` (the `#` heading, the
  one-line summary and the two links under it) into the hero, with buttons for the
  spec, the projects list and GitHub. The rest of the README follows, from its first
  `##` section. The version badge is read from the `**Version:**` line of `spec.md`.

## Adding a page

1. Write the markdown file wherever it belongs in the repository.
2. Add a `[[module.mounts]]` entry in `hugo.toml` that maps it into `content/`.
3. Add a `[[cascade]]` block with its `title`, `linkTitle`, `weight` and `editURL`.
4. If it belongs in the top navigation, add a `[[menu.main]]` entry.

## Previewing locally

Requirements:

- Hugo **extended** 0.172.0 or later ([install](https://gohugo.io/installation/))
- Go 1.24 or later. Hugo uses it to download the theme, which is a Hugo module
  pinned in `go.mod`.

From this folder:

```bash
hugo server
```

Then open http://localhost:1313/spec/. To produce the static site in `public/`:

```bash
hugo --gc --minify
```

## Checking links

```bash
bash check-links.sh
```

This builds the site into a temporary folder and uses
[lychee](https://lychee.cli.rs/) to check every internal link and `#fragment`.
External links are not checked. It needs `lychee` installed as well as Hugo and Go.

## Updating the theme

```bash
hugo mod get -u github.com/imfing/hextra
hugo mod tidy
```

## Known gaps

- Search is off, because it downloads FlexSearch from a CDN at build time.
- Deployment is tracked in tools-dir/spec#6.
- When you update the theme, check `layouts/home.html`,
  `layouts/_markup/render-heading.html` and
  `layouts/_markup/render-link.html` against the theme's own versions. All three are copies
  of theme templates with changes.
