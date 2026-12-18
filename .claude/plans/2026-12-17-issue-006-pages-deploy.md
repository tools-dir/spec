# Issue #6: Deploy to GitHub Pages via GitHub Actions

Issue: https://github.com/tools-dir/spec/issues/6 (part of #3)

## Decisions

- One workflow, `.github/workflows/pages.yml`, named "Website":
  - `pull_request`: build and link check only.
  - `push` to `main` and `workflow_dispatch`: build, link check, upload, deploy.
- Hugo extended 0.172.3 is installed from the release `.deb`, and lychee 0.24.2 from its
  release tarball. Both versions are pinned in `env`. Go comes from `actions/setup-go`
  using `site/go.mod`'s version, because Hugo needs it to fetch the theme module.
- `actions/configure-pages` runs only on deployments, and its `base_url` is exported as
  `HUGO_BASEURL`. Hugo reads this env var as config, so the link check and the build
  both use the real Pages URL, and a custom domain (#7) is picked up automatically.
  PRs use `baseURL` from `hugo.toml` and work before Pages is enabled.
  `check-links.sh` was tested with sub-path and root-domain base URLs.
- Concurrency: deployments share one group and are never cancelled. Each PR has its own
  group, which cancels superseded runs.
- Least privilege: `contents: read` by default. Only the deploy job gets
  `pages: write` and `id-token: write`.
- The README gets a "Website:" line in its intro. The site's home page drops the intro,
  so the line only shows on github.com.

## Needs a repository admin

- Settings → Pages → Source: "GitHub Actions".
- After the first successful deploy, set the repository's "Website" field to the URL.

## Tasks

- [x] Workflow
- [x] Docs in `site/README.md`
- [x] README link
- [ ] First real run on GitHub (only possible once pushed and Pages is enabled)
