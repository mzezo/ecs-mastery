# Deploying This Tutorial to GitHub

This repo is designed to live on GitHub with two rendering surfaces:

1. **Native GitHub rendering** — every `.md` renders on github.com as you browse. No setup needed.
2. **Interactive site via GitHub Pages** — MkDocs Material site with search, nav, dark mode, code-copy. Auto-built and deployed on every push to `main`.

Follow the steps below to get both working.

---

## 1. Create the repo on GitHub

Create a new empty repository named `ecs-mastery` (or whatever you want) on GitHub. **Don't** initialize with README/LICENSE/.gitignore — we have those.

## 2. Replace the placeholder username

The `mkdocs.yml` references `<your-username>` in three places. Replace them:

```bash
# macOS:
sed -i '' 's/<your-username>/YOUR_GITHUB_USERNAME/g' mkdocs.yml README.md

# Linux:
sed -i 's/<your-username>/YOUR_GITHUB_USERNAME/g' mkdocs.yml README.md
```

## 3. Push it

```bash
cd ecs-mastery
git init -b main
git add -A
git commit -m "Initial import — ECS mastery curriculum"
git remote add origin git@github.com:YOUR_GITHUB_USERNAME/ecs-mastery.git
git push -u origin main
```

## 4. Enable GitHub Pages

On github.com:

1. Go to your repo → **Settings** → **Pages**
2. Under **Build and deployment** → **Source**, select **GitHub Actions**
3. Save

That's it for Pages configuration. The workflow handles the rest.

## 5. Trigger the first deploy

The `pages.yml` workflow runs on push to `main`, so step 3 already kicked it off. Watch it:

- Go to your repo → **Actions** tab → **Deploy MkDocs to GitHub Pages**
- First run takes ~90 seconds

Once green, your site is live at:

```
https://YOUR_GITHUB_USERNAME.github.io/ecs-mastery/
```

## 6. (Optional) Set up branch protection

For a public tutorial repo, recommended:

- Settings → Branches → Add rule for `main`
- Require PRs before merging
- Require status checks to pass: `lint`, `mkdocs-build` (the lint workflow jobs)
- Dismiss stale reviews on push

---

## How the two rendering surfaces differ

| Feature | GitHub native | MkDocs site |
|---|---|---|
| Markdown rendering | ✅ | ✅ |
| Search across all docs | ❌ | ✅ (full-text) |
| Tab navigation | ❌ | ✅ |
| Dark mode | Depends on GitHub theme | ✅ |
| Code copy buttons | ❌ | ✅ |
| Mobile-friendly | Limited | ✅ |
| Edit-on-GitHub button per page | ❌ | ✅ |
| Admonitions (`!!! note`) | Shown as plain text | Rendered as boxes |
| Mermaid diagrams | ✅ (GitHub supports) | ✅ |
| Collapsible sections `<details>` | ✅ | ✅ |

Both stay in sync automatically because they read from the same markdown files.

---

## Updating content

Normal git flow:

```bash
# edit a file, e.g. modules/05-first-autoscaling/README.md
git add .
git commit -m "Clarify Target Tracking cooldown behavior"
git push
```

Within ~90 seconds the Pages site updates. GitHub-native rendering updates instantly on push.

## Running the MkDocs site locally

For previewing changes before pushing:

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

bash scripts/stage-docs.sh
mkdocs serve
# → http://127.0.0.1:8000
```

The `stage-docs.sh` script copies markdown into `docs_build/` (which mkdocs reads), so you run it any time you add a new page.

---

## Troubleshooting

### Pages workflow fails with "mkdocs build --strict" errors
Look at the Actions log. Usually one of:
- A nav entry points to a file that doesn't exist (check `mkdocs.yml` nav vs actual files)
- A Markdown file has a malformed admonition or code fence
- An internal link is broken (the `lint.yml` workflow catches these on PRs)

### Pages site shows 404 for some pages
The `nav:` in `mkdocs.yml` must match the staged paths under `docs_build/`. If you add a new module folder, add it to the nav.

### The `git-revision-date-localized` plugin warnings
They're harmless once your repo has history. They'd only fail the build if you passed `--strict` and used `enable_creation_date: true` with missing history — we don't.

### "Your site is ready to be published at..." but 404 on visit
Give it a minute after first enabling Pages. Hard-refresh. Check Settings → Pages shows the custom URL.

### Private repo
GitHub Pages on private repos requires GitHub Pro/Team/Enterprise. If you're on the free plan, keep the repo public — this tutorial is meant to be shared anyway.
