# Fork-Specific Changes

This file inventories intentional changes that are already merged into this fork's `main` branch but are not part of
upstream FlClash. Use it when resolving upstream-sync conflicts. Do not list work that exists only on an unmerged topic
branch.

When upstream adds equivalent behavior, prefer the upstream implementation and update or remove the corresponding entry
here. When keeping a fork change, preserve its intent rather than blindly retaining the old code around it. Update this
file in the same pull request that adds, materially changes, or removes a fork-specific change.

## Development And Release Workflow

Introduced by `a80e00c` and `f7eaa03`; extended by `98cece5` and `17349dc`.

- Documents the single-`main`, short-lived-topic-branch workflow, stable upstream tag synchronization, and fork release
  tags such as `v0.8.94-r1`.
- Adds fork CI, stable-upstream synchronization, and Windows amd64 plus macOS arm64 artifact/release workflows.
- Fork release tags rename packages with the `-r<number>` suffix and inject the same revision into **Tools > About**.
- Excludes `v*-r*` fork release tags from upstream's release workflow so a fork tag does not trigger both release paths.
- Primary files: `AGENTS.md`, `.agents/fork-workflow.md`, `.github/workflows/build.yaml`,
  `.github/workflows/fork-*.yaml`, `.github/scripts/rename_release_artifacts.dart`, `setup.dart`,
  `lib/common/package.dart`, and `lib/views/about.dart`.
- Conflict intent: retain fork tag isolation and the Actions-page workflow for syncing stable upstream tags. Adapt trigger
  syntax when upstream restructures its workflows.

## Tolerant Subscription Metadata Parsing

Introduced by `e317c3a`.

- Ignores empty, malformed, or non-numeric `subscription-userinfo` segments instead of throwing `RangeError` while a URL
  profile is added or updated.
- Treats metadata keys case-insensitively and defaults missing counters to zero.
- Primary files: `lib/models/profile.dart` and `test/models/profile_test.dart`.
- Conflict intent: keep malformed response headers from aborting an otherwise valid subscription download unless upstream
  has added equivalent or stricter safe parsing.

## Configurable Windows Helper Port

Introduced by `6fe1f1e`; UI aligned by `bb20d95`; adapted to the upstream protocol-6 Helper lifecycle during the
`v0.8.95` synchronization.

- Changes the Windows Helper default control port from `47890` to `47898` and exposes it under
  **Tools > Application** on Windows only.
- Keeps the fork-only setting at the end of the native settings list without a leading icon, marks its subtitle with
  `[plus]`, and emphasizes the current port value on the right.
- Stores the port as a machine-local preference outside configuration backup data. Changing it requests elevation,
  re-registers the Helper service with `--port`, restarts the core, and rolls back on failure.
- Rejects occupied ports and conflicts with mixed, HTTP, SOCKS, Redir, or TProxy ports. macOS, Linux, and Android behavior
  remains unchanged.
- Primary files: `lib/common/{helper,preferences,system}.dart`, `lib/core/desktop/helper_client.dart`,
  `lib/providers/actions/{core,setup}.dart`, `lib/views/application_setting.dart`, `lib/views/config/general.dart`,
  `services/helper/src/`, localization ARBs, and Helper/Core action tests.
- Conflict intent: preserve a distinct configurable Helper control port so users can use `47890` as a proxy port. Keep the
  Dart client, Windows service registration, and Rust listener port in sync if upstream changes Helper startup.

## Immediate Network Detection Retry

Introduced by `767077c`.

- Makes a tap on the dashboard network-detection card immediately cancel any active check, clear the stale result, and
  start a new IP check without waiting for the automatic-check debounce or cached-result shortcut.
- Primary files: `lib/providers/app.dart`, `lib/views/dashboard/widgets/network_detection.dart`, and
  `test/providers/app_test.dart`.
- Conflict intent: retain debouncing for automatic state-driven checks while keeping explicit user retries immediate.
