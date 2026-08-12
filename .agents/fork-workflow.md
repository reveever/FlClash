# Fork Development Workflow

This fork keeps local fixes easy to review while preserving a clear relationship with official FlClash releases.

## Long-Lived Branches And Remotes

- `origin` is this fork and receives normal pushes.
- `upstream` is `chen08209/FlClash` and is fetch-only for routine development.
- `main` is the fork's default, stable, and only long-lived integration branch.
- The code baseline is the newest upstream tag matching `v<major>.<minor>.<patch>` exactly. Tags containing suffixes such
  as `-pre` are not stable baselines.
- Do not create a permanent `dev` branch unless the fork later needs to stage several completed changes for a coordinated
  release. Short-lived branches and pull requests are the default.

Configure a local checkout so an unqualified push targets the fork:

```bash
git branch --set-upstream-to=origin/main main
git config remote.pushDefault origin
```

## Short-Lived Branches

Create every independent change from the current `main`:

- `fix/<topic>` for bug fixes.
- `feat/<topic>` for product features.
- `chore/<topic>` for Actions, agent guidance, dependencies, and repository maintenance.
- `sync/upstream-v<version>` for merging a new stable upstream tag.

Open a pull request back to this fork's `main`. Squash-merge `fix/*`, `feat/*`, and `chore/*` pull requests so each change
has one clear commit on `main`. Merge `sync/*` pull requests with a merge commit so Git retains upstream ancestry. Delete
the source branch after merge.

Fork-wide infrastructure belongs in `main`, not in a permanent infrastructure branch. When contributing a fix to the
upstream project, create a clean branch from the upstream maintainer's requested base and include only the relevant code
and tests.

## Synchronizing Stable Upstream Releases

Use the `Sync Upstream Stable` GitHub Actions workflow from the fork's default branch. With no input it selects the newest
exact `v<major>.<minor>.<patch>` upstream tag; an explicit stable tag can also be supplied. The workflow rejects prerelease
tags, merges the selected tag into a temporary `sync/*` branch, verifies the result, and opens a pull request to `main`.

Review and merge that pull request. Resolve conflicts locally only when the automated merge cannot complete. Do not copy
bare upstream `v<version>` tags to the fork, because they can trigger upstream release automation. The merged upstream tag
still remains recorded in Git ancestry.

Before resolving sync conflicts, review [fork-changes.md](fork-changes.md). After the sync, update that inventory when an
upstream implementation replaces a fork change or when conflict resolution materially changes the fork implementation.

## Fork Versions And Builds

Fork release tags keep the upstream version and append a short revision:

```text
v0.8.94-r1
v0.8.94-r2
v0.8.95-r1
```

Increment the revision for additional fork releases on the same upstream base and reset it to `r1` after adopting a newer
stable upstream version. Do not reuse or move a published tag.

Pull requests run validation. A merge or push to `main` builds stable Windows amd64 and macOS arm64 packages and stores
them as GitHub Actions artifacts. The `Fork Desktop Build` workflow can also be run manually from the Actions page for any
selected branch. Pushing a `v*-r*` tag adds the fork revision to every package filename and attaches the packages to a
GitHub Release for long-term download. For example, `v0.8.94-r1` produces names such as
`FlClash-0.8.94-r1-macos-arm64.dmg` and `FlClash-0.8.94-r1-windows-amd64.exe`. Tag builds also display the same revision,
such as `0.8.94-r1`, under **Tools > About**.

## Routine Flow

1. Run `Sync Upstream Stable` when a new official stable version is available and merge its pull request.
2. Create one short-lived branch from the updated `main` for each change.
3. Open a pull request and wait for validation.
4. Merge the pull request and let the desktop builds finish.
5. Download the Actions artifact for testing.
6. When the result is ready to retain, create the next `v<upstream-version>-r<number>` tag and use the Release assets.
