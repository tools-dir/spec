# Website

The project website is a [Hugo](https://gohugo.io/) site using the
[Hextra](https://imfing.github.io/hextra/) theme.

The pages are not copied into this folder. `hugo.toml` mounts the markdown files from
the repository root (`README.md`, `spec.md`, `faq.md`, `projects.md`) and
`scripts/README.md` as site content. Edit those files, not anything here, to change
what the site says. They must keep rendering well on github.com too.

Page titles, short navigation names and ordering are set in the `[[cascade]]` blocks
in `hugo.toml`, so the root markdown files need no front matter. Each of those files
starts with an `# H1` for github.com; the site drops it and shows the configured
title instead (see `layouts/_markup/render-heading.html`).

## Adding a page

1. Write the markdown file wherever it belongs in the repository.
2. Add a `[[module.mounts]]` entry in `hugo.toml` that maps it into `content/`.
3. Add a `[[cascade]]` block with its `title`, `linkTitle` and `weight`.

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

## Updating the theme

```bash
hugo mod get -u github.com/imfing/hextra
hugo mod tidy
```

## Known gaps

- Links such as `/spec.md` in the root README don't resolve on the site yet
  (tracked in tools-dir/spec#5, together with navigation).
- Search is off. It downloads FlexSearch from a CDN at build time.
- Deployment is tracked in tools-dir/spec#6.
