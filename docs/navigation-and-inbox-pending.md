# Navigation sidebar and Inbox home: what is still pending

> Last updated: 2026-11-29 · Context: Phase 1 task "Navigation sidebar and Inbox home with placeholder data" (see "Authenticated home and navigation" in `product.md`).

The shell and the home are built. Everything below is deliberately left for the phase that brings the real data, or needs a decision first.

## Replace placeholder data

All placeholder data lives in `app/services/workspace/placeholder_data.rb` and is only reachable through `?preview=inbox|empty|no_repositories` in development. `Workspace::Build` is the single place that mixes it with real records.

| When | What to do |
| --- | --- |
| Phase 2 | Point the empty Inbox action to the repository's open Issues. |
| Phase 3 | Inbox "Approve", "Merge" and "Failed" items, "In progress" runs and the sidebar counters (Inbox badge, Runs dot) come from runs, updated live with Turbo Streams. Remove `ITEMS`, `RUNS` and the `items` and `runs` methods. |
| Phase 3 | The model key only shows up when it is needed: "Assign to agent" is disabled with a link to Settings while there is none. No banner and no Settings dot for the model key until then. |
| Phase 3 | The "Docker is not responding" banner, once the sandbox can detect it. |
| Last placeholder removed | Delete `PlaceholderData`, `Previewable#preview_scenario`, the `?preview` tests and the "Datos de ejemplo" labels. |

## Links that still point to stand-ins

- Inbox row actions go to `/runs` (Approve, Failed) or `/repositories` (Merge). They should open the run page and the pull request page when those exist.
- Code is implemented. The other repository sections and global Runs show phase notices. Settings manages access tokens, the DeepSeek key, theme and language.

## Configuration problems

- The "Docker is not responding" banner has its copy and its place, but nothing detects the problem yet (Phase 3, with the sandbox).
- The banner action links to `/settings`.

## Tests

- There is no browser test setup (no Capybara or Selenium). The home states, the sidebar, the expansion and the ignored `?preview` are covered by integration and component tests. Stimulus behavior (one repository expanded at a time, small-screen menu) was checked by hand.
- Decision needed: add Capybara with Selenium for real system tests. It is a new dependency, so it needs approval first.

## Decisions to confirm

- Copy is in Spanish (default locale) with English in sync. Which locales ship is still an open decision.

## Development gotcha

Running `bin/rails test` regenerates `public/assets` (git-ignored). While that folder exists, `bin/dev` serves stale CSS and JS. If the UI does not reflect a change, delete `public/assets` and restart the server.
