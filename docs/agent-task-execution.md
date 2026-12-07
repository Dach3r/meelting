# Agent task execution across repositories

Meelting Phase 2 is complete. Pull request creation, merging and reverting were exercised on the target instance. Phase 3 adds isolated agent execution and publication of its results as pull requests.

## Where to resume

Session state on 2026-12-02: owner-scoped tasks are implemented and verified on the target Meelting instance. The migration `20261201190000_move_tasks_to_users.rb` moves existing tasks to their owners. During implementation, the full local Rails suite passed with 551 tests, and 27 focused tests passed after the route and view adjustments.

The single-repository Phase 3 workflow was validated on the target Meelting instance on 2026-12-02. OpenCode used DeepSeek to produce the expected README patch in `agent-smoke-test`, and the test command passed with exit code 0. Approval published a review branch and an open pull request labeled `code_review`. The target branch stayed at `4e97fb1` through publication. After manual merge, `master` advanced to `5ab5ad6` and its README contained `updated`. The acceptance evidence is recorded in the [smoke test pull request](https://meelting.treecker.com/notry34/repositories/agent-smoke-test/pull_requests/01eed1d3-64fc-4e09-bda1-58308de73032). Organization ownership, multi-repository runs and automatic merge remain upcoming.

## Run the first implementation

Apply the database migrations on the machine that executes the Rails jobs:

```sh
bin/rails db:migrate
bin/rails db:seed
```

The worker needs access to Docker, the configured bare Git storage and the Rails application database and encryption settings. Development uses Rails' in-process job adapter. In a native production installation, run a Solid Queue worker using `RAILS_ENV=production bin/jobs` where those dependencies are available. If Puma already runs Solid Queue there, use that worker or disable its in-process queue before starting a standalone worker. The default Compose web container does not include a Docker CLI.

### Runner images

Each run builds its runner image from the toolchain detected at the run's base commit, so no manual `docker build` is needed. Detection reads only root-level manifests and lockfiles, in this order: Ruby (`Gemfile`), Python (`uv.lock`, `requirements.txt`, `pyproject.toml`), Node.js (`package.json`), Go (`go.mod`), Rust (`Cargo.toml`), Elixir (`mix.exs`), PHP (`composer.json`). A repository with none of them gets the generic runner, which only runs OpenCode and the test command.

- **Version:** `.ruby-version`, `.python-version`, `.nvmrc`/`.node-version` or `engines.node`, `go.mod`, `rust-toolchain(.toml)`, `.tool-versions`, the PHP constraint in `composer.json`. Values that are not plain versions fall back to a default.
- **Dependencies:** installed during the image build from the lockfile at the base commit, with network access limited to the approved registries: rubygems.org, registry.npmjs.org, pypi.org and files.pythonhosted.org, crates.io, proxy.golang.org, hex.pm and packagist.org. The runtime container keeps `--network=none`.
- **Services:** PostgreSQL runs inside the container when the project uses it (`pg` gem, `psycopg`/`asyncpg`, `pg` npm package, `postgrex`, `pdo_pgsql`). Ruby projects run `bin/rails db:prepare` before the test command.
- **Cache:** the image tag is `meelting-agent:<ecosystem>-<hash>`, where the hash covers the generated Dockerfile, the runner and the dependency manifests. An existing image is reused, and a change to any of those inputs builds a new one. Builds time out after 30 minutes.

Ruby test runs install gems with `BUNDLE_WITHOUT=development`, so development-only Git sources are not fetched during the build.

The build runs repository-controlled install steps. npm, pnpm and Yarn run with `--ignore-scripts`, Composer with `--no-scripts`, and Go with `GOSUMDB=off` (the `go.sum` entries still verify module contents). Bundler native extensions and Cargo build scripts still run.

In Meelting, activate profiles from the Agents catalog, save a DeepSeek key, and link a task to one initialized test repository. Select and save one or more active profiles in the task, provide a test command, and start the run. The task displays the base commit, profiles, summary, downloadable patch, test output and exit code. A failed test keeps the proposal visible and marks the run failed. A second run can start after the first finishes.

The worker packs the pinned Git commit without writing to the source repository. Docker runs with no external network, no host mounts and a temporary working directory. The worker forwards authenticated model requests over the container's standard I/O to the fixed DeepSeek endpoint. The runner image is built per repository toolchain and its dependencies are installed at build time (see Runner images). Live event streaming is a later part of the design.

### Agent profiles

Meelting maintains the global catalog. Each account activates profiles independently, and a task can select multiple active profiles alongside a human assignee. The catalog stores Markdown instructions in `agents.instructions`. Run `bin/rails db:seed` to apply the catalog's current instructions to each profile. One OpenCode execution applies the selected instructions together and returns one proposal. Each run keeps the selected instructions captured when it was queued. Deactivation removes the profile from the account's tasks and leaves existing run records intact. Orchestrator coordinates the selected profiles within that same execution. It cannot select or dispatch separate specialists. Analysis and review tasks can return findings directly on the task without producing a patch.

### Approve and publish

Review **Proposed diff** on a successful run with passing tests, then choose **Approve proposal** and confirm **Publish pull request**. Meelting applies the saved patch against the pinned commit, publishes an `agent/<run-id>` branch and opens one PR with the repository's **Code review** label. The run links to the PR. The target branch remains unchanged until someone merges the PR.

If the target branch advances before approval, run the task again to validate against the new commit. Repeated approval requests for an already published run return the same PR. The initial implementation uses the standard review label. Per-repository publication policies remain part of the multi-repository design.

## Task ownership and navigation

A task belongs to the account or organization coordinating the work. In the current user-owned implementation, the main list is `/:username/tasks`, for example `/notry34/tasks`. Details use `/:username/tasks/:id`. The repository's Tasks tab links to the same list with `?repository=:slug`; the old repository task URLs redirect to the corresponding list or task with that filter. The sidebar and Inbox link to the owner's list.

A task can be recorded without a repository, or linked to several active repositories belonging to its owner. Repository labels attached to a task still belong to their respective repositories and can only come from linked repositories. The migration assigns existing tasks to their repository's owner and preserves each original repository link, task ID, assignee, labels and comments. A visitor can see a task when it has at least one linked repository and all linked repositories are active and public.

When organizations are introduced, an organization such as Recorrido will have its own namespace, for example `/recorrido/tasks`. Organization tasks can only link repositories belonging to that organization, and personal tasks can only link repositories belonging to the user. Organization membership and repository permissions will govern who can access or execute the task. Meelting must check ownership and the actor's repository access on the server when storing links and again before starting an agent run. Tasks intended for agent execution also need at least one authorized repository at dispatch.

### Task creation drafts

Opening the new-task wizard creates a private task in `created` state. Its ID stays in the URL, for example `/notry34/tasks/:id/wizards/details`, so two newly opened forms can be edited independently. The task stores the current `wizard_step`; Wicked supplies the step order. The form saves changes when the owner confirms navigation between steps. Cancel deletes the unfinished task.

Owners can resume unfinished work from **Drafts** in the task list. Publishing validates and activates the same task ID with the selected operational status. To purge tasks that have stayed in `created` without changes for more than 30 days, run `bin/rails tasks:purge_created`. Pass a different retention period with `bin/rails 'tasks:purge_created[14]'`. The command leaves published tasks, including `in_progress` tasks, intact.

## One task, one execution, one set of changes

A task describes a user-facing outcome. It can cover one repository or several repositories that need to change together. The task specifies the repositories it may use, which ones the agent may edit, and the target branches for proposed changes. A repository may be included for context or integration tests alone.

Each execution gets a fresh workspace, based on the recorded starting commit of each repository. The agent works through the task inside that workspace, including running applicable tests, then returns the proposed changes as one result. An execution has a finite time and resource budget and a visible terminal outcome. A repeat execution gets a fresh workspace. Concurrent tasks have independent copies of the code.

Meelting stores the proposed changes and evidence outside the workspace before disposing of it. Evidence includes the starting commits, per-repository diffs, commands and results, and any checks that could not be run. A failure or timeout remains visible on the task. Checks that were skipped or could not run are shown as such.

## Runner and isolation

Rails records the task and enqueues the execution through Solid Queue. A worker runs OpenCode in headless mode and reports progress to Meelting. The runner can live on the same machine as Meelting or on a separate machine. The Meelting web application can run natively while the worker uses Docker.

For the initial Docker runner, each execution has its own temporary container started from a cached image built for the repository's toolchain. All repositories required by the task can be available in that one workspace. Creating or assigning a task does not start a container by itself. The sandbox gets resource limits, a deadline and restricted network access. A dedicated worker or restricted Docker socket proxy keeps Docker control out of the web process. Native execution of the agent would leave the workspace isolation and network restrictions untested.

This follows the runner pattern used by GitHub Actions and GitLab CI/CD. A runner accepts a job and prepares an execution environment. GitHub-hosted jobs normally receive fresh VMs, while GitLab Runner's Docker executor uses a container per job. A Meelting job gives OpenCode a task and a set of authorized repositories, and OpenCode chooses the edits and relevant test commands within that scope.

## Network and credentials

The agreed outbound policy allows DeepSeek through a local proxy, Meelting for authorized repository access, and explicitly approved dependency registries. Other outbound destinations are blocked. Registries support dependency installation during builds and tests. The exact allowlist depends on the project and still needs to be specified.

The user's DeepSeek key stays encrypted in Meelting until the proxy needs it. OpenCode calls the proxy with a short-lived credential scoped to the execution. The proxy validates the credential, adds the user's DeepSeek key to the upstream request and returns the response. Neither the provider key nor the proxy's upstream authorization header belongs in the agent environment or execution logs.

The agent receives only the repository access necessary to read the inputs. Write access to the isolated copies is controlled separately from permission to publish branches. Meelting's publisher holds the credentials needed for publication. Those credentials stay outside the agent environment.

## Validation and pull request publication

1. The agent makes and tests changes in its isolated workspace. Tests can exercise several proposed repository versions together. No branches are pushed and no pull requests are opened during this execution.
2. Meelting saves the proposed changes and presents the per-repository diffs and test evidence. Failed or missing required checks block publication. The current roadmap keeps human approval before opening pull requests. This publication gate is separate from each repository's merge policy.
3. After validation and approval, Meelting publishes one branch and opens one pull request in each repository with changes. Each PR carries a configurable review label and links back to the task. Its description includes the objective, changes, tests and results, risks and dependencies on other PRs. Repositories used only as inputs produce no PR.
4. The task shows a combined implementation summary and lists every PR with its repository, link, review and check status, and merge status. If publication succeeds for only part of the set, the task shows which PRs exist and which are pending. A retry publishes the missing PRs without duplicating the ones already created.
5. If a target branch moves before integration, validate the proposed change against the current target state. The original run's validation remains available as evidence of what was tested.

Pre-publication tests cover the proposed changes before Meelting writes to the original repositories. PR-triggered CI provides the second gate after publication and before integration. The objective is to enforce the required checks and preserve the evidence used for the decision. Test results cannot provide a guarantee that every possible regression has been ruled out.

## Merge policy per repository

- **Manual merge.** A person reviews and merges the PR in its repository, subject to that repository's protections and required checks.
- **Automatic merge.** Meelting waits for the repository's required CI checks to pass for the current proposed commits. It also waits for required approvals and prerequisite PRs. Failed, pending or stale checks keep the PR waiting. When the required checks cannot be determined, automatic merge stays blocked.

A single task can use both modes. The review label makes the PRs discoverable and the repository's policy determines whether a person must merge. Meelting tracks the set without treating it as a single Git transaction. Merges happen separately, so the task shows partial completion and any dependency that is blocking a downstream PR. Where a change spans releases, each intermediate state needs to remain compatible. A dependency on a deployment also needs evidence of deployment when a merge alone is insufficient.

The roadmap keeps built-in CI/CD outside the first milestone. Automatic merge requires a source of trusted check results from the repository's CI integration. The contract for receiving those results and the first CI provider are open decisions. A repository without that integration can still use manual merge.

## Example with the Ibilbidea app workspace

The existing `ibilbidea-app.code-workspace` groups three Git repositories:

| Repository | Role in a task that changes a ticket field |
| --- | --- |
| `ibilbidea` | API and backend changes. Introduces the field while preserving compatibility with installed clients. |
| `ibilbidea-app-ios` | iOS consumer. Native Xcode builds and tests require a macOS runner. |
| `ibilbidea-app-android` | Android consumer. Its build and tests use the Android toolchain configured for the project. |

One task can change the backend and both mobile clients, start the modified backend in a test environment and validate the clients against it. The result can contain three linked PRs. The backend PR can require manual review, Android can use automatic merge after its checks and the backend prerequisite pass, and iOS can follow its own policy. If only Android changes, the task still includes integration evidence from the backend but publishes only the Android PR.

A Docker runner can cover the first Meelting end-to-end test. Full validation of the Ibilbidea example will also need a way to run required iOS checks on macOS and record their results against the same proposed revisions.

## First end-to-end test and open decisions

The proposed first check is to launch the task from the existing Meelting instance, run OpenCode in Docker on the worker, and use a disposable test repository. Verify that a run can read the repository, make and test a small change, save logs and diffs, and discard its sandbox. Confirm that the source repository stays unchanged until publication is approved. Then verify the review label, PR link, task summary and manual merge. The next checks exercise multiple repositories, partial publication and automatic merge with trusted CI results.

The first test location is a proposal. The remaining design work includes selecting the runner host and approved registry endpoints, defining how read-only Git credentials are scoped, deciding how tasks select authorized repositories, and choosing how Meelting receives and enforces CI results. The macOS runner and deployment dependencies are needed when a task's required validation includes them.
