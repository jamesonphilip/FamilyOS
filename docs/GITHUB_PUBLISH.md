# GitHub Publish Guide

## Current Local State
- Repository path: `FamilyOS/`
- Branch: `main`
- Initial commit: `9ad9636`

## Authenticate GitHub CLI
Run on this machine:

```bash
gh auth login --web --git-protocol https
```

Or use a token:

```bash
export GH_TOKEN=YOUR_TOKEN
gh auth status
```

## Create and Push Repo
From project root:

```bash
cd FamilyOS
gh repo create FamilyOS --source=. --remote=origin --push --public
```

If the repo already exists:

```bash
cd FamilyOS
git remote add origin https://github.com/<YOUR_USER>/FamilyOS.git
git push -u origin main
```

## Verify
```bash
git remote -v
git branch -vv
gh repo view --web
```
