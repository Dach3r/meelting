# Meelting — Product Vision

> Source of truth for what Meelting is, why it exists, what has been decided, and what to build first.
> Last updated: 2026-11-29 · Owner: David

## How to use this document (for Claude Code)

- **This document defines the product.** Read it before planning or writing code. When a request conflicts with it, point out the conflict and ask before proceeding.
- **Decision status matters.** In the Decisions table:
  - **Decided**: build on it without asking.
  - **Proposed**: use it as the default, but confirm with David before work that is hard to undo (database schema, infrastructure, public interfaces).
  - **Open**: do not assume an answer. Ask.
- **Technical conventions live in `CLAUDE.md`.** Stack, testing, linting, i18n, migrations, architecture layers and commit format are defined there and take precedence. This document does not duplicate them. When Meelting hosts itself, `CLAUDE.md` stays hand-written (see "Project Memory").
- **Stay inside the current milestone.** Anything listed under "Out of scope" needs explicit approval, even if it looks small.
- **Dogfood Project Memory.** When a decision is made during the work, record it as a decision record in `.project/decisions/` once that structure exists (see "Project Memory"). Until then, update the Decisions table here.
- **Ask instead of guessing.** If something here is ambiguous or missing, ask a specific question with options rather than inventing context.

## Vision

Meelting is an open source, self-hostable code collaboration platform where humans and AI agents understand, build and maintain software together. It provides shared project memory, controlled autonomy, and a traceable record of what every agent does.

Meelting is an experiment, not a commercial product for now. The goal is to build it, use it daily on real projects, and see whether it gains traction. Monetization is out of scope. The AGPL-3.0 license keeps the option of a hosted instance open for the future.

The promise: a developer should not have to explain to an AI how their project works every time a task starts. The repository holds the project's knowledge, not just its code.

## The problem

Agents can already research, implement and test, but they work without the project's accumulated knowledge and outside the flow where the code lives.

- Code, tasks, documentation and decisions live in separate systems.
- Each agent session rebuilds context from scratch, and what it learns is lost when it ends.
- An agent can implement something correct that contradicts an architectural decision it never saw.
- Agent output is integrated into the pull request and review flow by hand.

The problem is not generating code. It is getting AI to understand the project, take part in its process, and leave that knowledge available for the next task.

## Landscape and differentiation

Multi-agent orchestration, agent identity and the task-to-PR flow already exist on GitHub and GitLab. Meelting implements them because they are necessary, not because they differentiate it.

| Platform | What it already offers | Conditions |
| --- | --- | --- |
| [GitHub Agent HQ](https://github.blog/news-insights/company-news/welcome-home-agents/) (October 2025) | Mission control to assign, steer and track multiple agents; agents from Anthropic, OpenAI, Google, Cognition and xAI; per-agent identity, access control and branch controls | [Included with paid Copilot subscriptions](https://www.directionsonmicrosoft.com/reports/github-agent-hq-brings-agent-governance-third-party-support/); repositories on GitHub |
| [GitLab Duo Agent Platform](https://docs.gitlab.com/user/duo_agent_platform/) | Foundational, custom and external agents; flows; a [Knowledge Graph](https://docs.gitlab.com/user/project/repository/knowledge_graph/) (beta) that models files, classes, functions and their relationships | Repositories on GitLab |

What Meelting bets on, which neither offers today:

1. **Memory of the "why", versioned in the repository.** Decisions, conventions and constraints live in files that travel with the code, with traceable sources, readable by any agent, even outside Meelting.
2. **Open source and self-hosted, with any model.** No vendor subscription; users bring their own API keys (BYOK).
3. **A platform designed around agent work.** This is the weakest bet, because GitHub and GitLab are moving in the same direction. It only counts if it shows in daily use.

## Principles

1. **AI-native, not AI-added.** Agents have contextual access to the project and take part in its processes. They are not a chat window next to a repository.
2. **A repository is knowledge, not just code.** What the system does, how it is organized, why decisions were made, and which conventions it follows.
3. **Humans and agents as collaborators.** Every agent has an identity, permissions and a visible activity history.
4. **Autonomy with control.** Users decide what each agent may do and which actions require approval. No black boxes.
5. **Compatible with Git and existing tools.** Standard Git, and memory that Claude Code or Codex can read without any integration.
6. **Open.** AGPL-3.0 code, self-hosted first, any model provider.

## Glossary

| Term | Meaning |
| --- | --- |
| Repository | A Git repository hosted by Meelting, stored as a bare repo on disk |
| Agent | An AI participant with an identity and permissions. Either an external CLI agent (Claude Code, Codex) or, later, Meelting's own runtime |
| Agent run | One execution of an agent on one task, inside its own sandbox |
| Run event | One step of a run (file read, edit, command, message), stored and streamed live to the UI |
| Sandbox | A Docker container created for a single run and destroyed afterwards |
| Approval gate | A point where a run stops until a human approves (in the first milestone: before opening the PR) |
| Project Memory | The project's knowledge, stored as versioned Markdown in `.project/` and indexed by Meelting |
| Decision record | One file in `.project/decisions/` describing a decision, its context, consequences and sources |
| BYOK | Bring your own key: model API keys belong to the user, not to Meelting |
| Inbox | The authenticated home: the list of things that need a human decision (see "Authenticated home and navigation") |

Suggested core entities for the first milestone. This is a starting point, not a schema: propose the actual schema to David before creating migrations.

| Entity | Purpose |
| --- | --- |
| User | Account and authentication |
| AccessToken | Personal token for Git over HTTPS and API access |
| Repository | Metadata for a hosted Git repository |
| Task | A unit of work owned by a user and linked to zero or more of their repositories, assigned to a person or agent, with status, priority, labels and comments |
| PullRequest | A request to merge one branch into another in the same repository |
| Comment | Discussion on a task or pull request |
| Agent | An agent definition: kind, name, permissions |
| AgentRun | One run of an agent on a task: state, branch, sandbox, result, approval |
| RunEvent | Ordered steps of a run |
| ProviderCredential | A user's encrypted model API key (BYOK) |
| Memory index tables | Derived index of `.project/` content; shape defined with the indexer |

## Decisions

| Decision | Choice | Rationale | Status |
| --- | --- | --- | --- |
| Nature | Open source experiment, no commercial goal for now | Find out whether it works and gains traction before thinking about a business | Decided |
| Git hosting | Self-hosted: bare repos on disk, Smart HTTP via `git http-backend` and the git CLI | Full control of the agent workflow; the cost is building a forge's foundation | Decided |
| Stack | Rails 8 + Hotwire monolith; Go only for a concrete need | Most productive stack for a solo developer; GitLab proved a Rails forge works | Decided |
| Database | PostgreSQL | Full-text search for the memory index; pgvector later if semantic search is needed | Decided |
| Technical conventions | Defined in `CLAUDE.md`, which takes precedence over this document | Already agreed; one source avoids drift | Decided |
| Document location | `docs/product.md` | `CLAUDE.md` keeps documentation in `docs/` with kebab-case names | Decided |
| Agents | Own runtime (RubyLLM, BYOK) + external CLI agents in headless mode (OpenCode first; Claude Code and Codex later), all in Docker sandboxes | Own control without giving up the best existing agents | Decided |
| Agent order | OpenCode headless with DeepSeek as the first harness and provider; own runtime after the first milestone | OpenCode is open source and provider-agnostic, and DeepSeek keeps BYOK cost low; a capable agent from day one without writing an agent loop | Decided |
| Memory | Versioned files in `.project/` as the source of truth, indexed in the database | Traceable, portable, and readable by external agents without integration | Decided |
| `AGENTS.md` / `CLAUDE.md` ownership | Hand-written files with a generated block between markers; Meelting rewrites only that block. `CLAUDE.md` imports `AGENTS.md` and adds its own rules | The repo keeps hand-written conventions (as Meelting's own does) while memory summaries stay fresh | Decided |
| Deployment | Docker Compose is the official path for self-hosters; Kamal deploys David's own instance | Self-hosting is the foundation of an open source project; Kamal is already in the stack | Decided |
| Public instance timing | After the first milestone | The most expensive and risky piece, and the success criterion does not need it | Proposed |
| First milestone | Meelting hosts itself | Shortest path to the success criterion | Decided |
| Merge from the UI | Merge commit only, built with `git merge-tree` + `git commit-tree` on the bare repo (no worktree), with a per-repository lock against concurrent pushes | Avoids worktree I/O and cleanup; conflicts are reported, not resolved, in v0 | Decided |
| License | AGPL-3.0 | Asymmetric: can move to MIT later, not the other way; protects a future hosted instance | Decided |
| Contributions | DCO (`Signed-off-by`), no CLA | Low friction. Trade-off: relicensing later needs consent from every contributor, so keep external contributions minimal until the license question is final | Decided |
| Success criterion | Daily use on David's own projects | A verifiable signal that does not depend on third parties | Decided |
| Weekly hours | Not fixed on purpose; no time commitment | The roadmap carries no dates or estimates | Decided |
| Evaluation date | Not set | Without a date the experiment is never evaluated (see risks) | Open |
| Sandbox network policy | Allow outbound access to DeepSeek, Meelting and explicitly approved dependency registries | Lets the agent use the model, work with the repository and install dependencies | Accepted |
| BYOK key handling | A local proxy outside the agent container authenticates requests to DeepSeek with the user's key | OpenCode reaches DeepSeek through the proxy, which keeps the provider key outside the sandbox | Accepted |
| App navigation | Workspace sidebar for Inbox and Runs; repository section menu for Code and repository-specific work; Settings in the account menu | Keeps global navigation available while repository sections stay with their repository | Decided |
| Authenticated home | The home is the Inbox: things that need a decision, plus runs in progress. Nothing else | Notifications are out of scope, so the home is the only place a run waiting at the gate is seen; anything that is not a decision makes it harder to see | Decided |
| Rejected run | The run stays in history as rejected and leaves the Inbox; its task remains available for reassignment. No automatic retry | Keeps the gate simple and inside the milestone; retry with feedback can come later | Decided |
| Home placeholder data | The navigation shell and home are built before Phases 2–3 using placeholder data from one clearly labelled source; no models or migrations for future-phase entities | Lets the layout be built and reviewed early without creating schema ahead of its phase | Proposed |
| Task workflow | Tasks have manually managed `to_do`, `in_progress`, `blocked` and `completed` statuses; priority is low, medium, high or urgent; assignments target the repository owner or one of their agents | Keeps task tracking independent from agent execution while supporting human and agent work | Decided |
| Task labels | Labels are case-insensitive, reusable across repositories in the instance | Makes a shared vocabulary available without repository-specific setup | Decided |
| Onboarding | No checklist; contextual empty states per feature, shipped with that feature's phase | A checklist couples the home to features that don't exist yet and is seen once in a single-user self-hosted product | Proposed |
| Model keys | One `ProviderCredential` per user and provider; supports DeepSeek, Anthropic, OpenAI, Gemini, Grok and Kimi (string enum with a `CHECK`). The key is encrypted with Active Record Encryption, its keys read from environment variables; status is `unverified`, `valid` or `invalid` (`invalid` is reserved for a future re-check of stored keys and is not reachable yet) | DeepSeek is the first provider; env keys fit Docker Compose self-hosting. Losing the encryption keys makes stored model keys unrecoverable | Decided |
| Model key validation | Synchronous on save with a cheap provider call (listing the selected provider’s models) and a short timeout, never while rendering a page. A rejected key is not saved; a timeout or network error saves it as `unverified`, and Settings offers to retry by saving it again | The user learns right away whether the key works, without a background job or a slow page | Decided |
| License templates and detection | The new repository form offers the 13 licenses of `License::SELECTABLE_KEYS` (default "No license"), stored as a `licenses` catalog (name and description synced from `licensee` metadata by `db/seeds.rb`); `repositories.license_id` records the license chosen at creation. Its template comes from `vendor/licenses/<key>.txt` (choosealicense.com texts vendored by `licensee`) and becomes an "Initial commit" with a single `LICENSE` file, written with git plumbing on the bare repo under the per-repository lock, with the user as both author and committer, so every commit the app creates is attributed to the signed-in user. Only `[year]` and `[fullname]` are filled. The displayed license is always detected with `licensee` from the default branch's license file and cached by commit SHA; `license_id` is not used for display | Matches GitHub's behavior with the same library and catalog; the repository content stays the source of truth, so a later commit that changes `LICENSE` updates the display without a post-receive hook | Decided |
| Web file editing | Owners edit text files from the browser (renaming them included) and create new files in a folder. Each save is a commit built with git plumbing. The user chooses whether to commit to the branch or to a new branch, which then opens a pull request. The branch must not have moved on that file since it was opened; otherwise the save is refused, the upstream change is shown, and the typed text stays in the editor. Folders cannot be edited. Only the owner can write until repositories have collaborators. Commit author is the user and committer is the configured Meelting identity. The editor is a plain textarea with line numbers and no syntax highlighting, to avoid a JavaScript dependency | Editing from the web is part of Meelting's own repository workflow, and a new branch keeps it behind the same pull request review as agent work. Commits to the branch skip that review, so the owner decides when to use them | Decided
| Visual style | shadcn/ui-inspired look (zinc neutrals, 1px borders, 8px radius, Geist) built with Hotwire, without React | Quiet and dense for daily use; the look is adopted, not the React components | Proposed |

## Architecture

One Rails monolith covers the UI, Git and orchestration. Code executed by agents runs isolated, in one container per run.

### Components

```
Clients                 Rails 8 monolith                         Isolated execution
-------                 ----------------                         ------------------
Browser  ───────────▶   UI + API (Hotwire, Turbo Streams)
Git client (HTTPS) ──▶  Git Smart HTTP (git http-backend, git CLI)
SSH (later, Go)  ┄┄┄▶   Agent runs (Solid Queue jobs)  ────────▶ Docker sandbox per run
                        Memory index (re-indexes .project/)         - external agents: OpenCode (later Claude Code, Codex)
                                                                    - tools: shell, tests, file edits
                                │                     │                        │
                                ▼                     ▼                        ▼
                        Bare repos on disk      PostgreSQL              Model providers (BYOK)
                        (code + .project/)      (data + index)          DeepSeek first; others later
```

- **Git.** Smart HTTP through `git http-backend`; trees, diffs and blame through the git CLI. Access tokens never go in the remote URL: the push commands show a credential-free URL and git asks for username and token, so the credential helper stores them. Merges use `git merge-tree` and `git commit-tree` under a per-repository lock. An optional OpenSSH service uses Rails to authorize account keys and shares the repository volume and push lock with Smart HTTP.
- **Agents.** Solid Queue jobs orchestrate runs. The own agent loop (later) runs in the job with RubyLLM and executes its tools inside the sandbox. External agents run as CLI processes inside the sandbox.
- **Why Ruby is enough.** There is an official MCP SDK for Ruby, and RubyLLM covers multiple providers, DeepSeek included. Meelting does not need an agent SDK in Ruby: external agents run as CLIs.
- **Self-hosting.** A Docker image of the app + PostgreSQL + a Docker daemon for sandboxes. Mounting the Docker socket into the app is equivalent to root access on the host, so use a separate runner or a socket proxy with limited permissions.

### Agent run lifecycle (first milestone)

See [Agent task execution across repositories](agent-task-execution.md) for the full design, including isolation, validation, publication and merge policies.

1. A user assigns a task to an agent.
2. A Solid Queue job creates an AgentRun and starts an isolated workspace with copies of the authorized repositories, each pinned to its starting commit. The agent can edit designated copies and has no credentials to write to the source repositories.
3. The agent (OpenCode in headless mode, using the user's DeepSeek API key) works on the task with `.project/` available as context.
4. Every step is stored as a RunEvent and streamed to the UI with Turbo Streams.
5. When the agent finishes, Meelting saves the proposed changes, the implementation summary and the results of validation across the affected repositories, then destroys the sandbox. Publication follows the task's validation and approval gates.
6. Meelting publishes one branch and opens one pull request in each changed repository, with a configurable review label and a link back to the task. The task lists all pull requests, their status and the implementation summary. If publication fails partway, the task shows which pull requests were created and a retry publishes only those still missing.
7. Each repository configures manual or automatic merge. In manual mode, a person reviews and merges its pull request. In automatic mode, Meelting waits for all required CI checks to pass on the current commits and for required approvals and prerequisite pull requests to be satisfied. A task can declare merge order when changes span repositories. The task shows which merges are pending, including when only part of the change has merged.

A pull request opened by an agent includes: objective, summary of changes, files affected, decisions made, tests run and their results, risks identified, and proposed changes to `.project/`.

## Project Memory

Memory lives in the repository as versioned Markdown files; Meelting only indexes it. If someone leaves Meelting, the memory leaves with their code.

Proposed structure for v0:

```
.project/
  overview.md        what the system does and for whom
  architecture.md    modules, responsibilities and how they relate
  conventions.md     team rules and code conventions
  known-problems.md  technical debt, risks and known constraints
  decisions/
    0001-<title>.md  context, decision, consequences and sources
AGENTS.md            hand-written + generated block (summary and links to .project/)
CLAUDE.md            imports AGENTS.md, adds its own hand-written rules
```

Rules:

- **Traceability.** Every decision links to its sources: the task, pull request or commit that produced it. A claim without a source is marked as such.
- **Agents propose, humans approve.** An agent that learns something updates `.project/` in its own pull request, and the change goes through review like any other.
- **Derived index.** A post-receive hook enqueues a job that re-indexes `.project/` in PostgreSQL. The index can be deleted and rebuilt from the repository at any time.
- **Compatibility without integration.** `AGENTS.md` and `CLAUDE.md` let Claude Code, Codex and other agents read the memory even when they run outside Meelting.
- **Generated block.** Meelting rewrites only the section between its markers in `AGENTS.md`; everything outside it is hand-written and never touched.
- **Conventions.** Until Meelting generates it, `.project/conventions.md` points to the hand-written conventions in `CLAUDE.md` rather than duplicating them.

Open question: the exact format of each file (frontmatter, required fields of a decision record) must be defined before writing the indexer.

## Authenticated home and navigation

The home answers one question: what needs me right now? Notifications are out of scope in the first milestone, so the home is the only place where a finished, failed or waiting run is seen. Anything that is not a pending decision lives somewhere else.

### Sidebar

The workspace sidebar links to Inbox and Runs. It can collapse to an icon rail on desktop and opens from a menu on mobile. The account menu provides access to Settings and sign-out. Repository navigation lives in the repository's own section menu, and the repository list provides the entry point for creating a repository.

### Home blocks

Exactly two blocks, in this order.

**1. Inbox.** One list, sorted by how long each item has been waiting (oldest first). Each row has a type label, a title, one context line (repository · agent · relative time), at most one flag, and one action.

| Type | When it appears | Flag (only when true) | Action | Leaves the Inbox when |
| --- | --- | --- | --- | --- |
| Approve | A run is waiting at the approval gate | "Tests failed" | Review → run page | Approved or rejected |
| Merge | An agent pull request is open | "Modifies .project/" or "Has conflicts" | Open → pull request | Merged or closed |
| Failed | A run ended with an error (tests, sandbox timeout, agent CLI error) | — | View run → run page | Dismissed, or a new run starts on the same task |

Details (diff size, cost, tests run, memory used) belong on the run and pull request pages, not on the row.

**2. In progress.** Up to three running runs, each with its task, elapsed time and last run event, updated live. A "View all" link goes to Runs when there are more.

### States

- **Empty Inbox.** "Nothing needs you" with one action: "Assign a task", which goes to the owner's Tasks.
- **First visit.** There is no setup checklist. Each missing piece shows up where it is needed: no repositories → the home shows "Create repository" instead of the Inbox; an empty repository → its page shows the push URL, commands and an inline "Generate token"; no model key → "Assign to agent" is disabled with a link to Settings. Each empty state ships in the phase of its feature.
- **Configuration problem.** Phase 3 adds a banner above the Inbox when Docker is unreachable. A missing model key is handled where a user assigns a task to an agent.

### Not on the home

- Activity feeds (commits, comments, pushes).
- "Assigned to me" filters: there is a single user in the first milestone.
- A separate memory block: memory changes arrive as pull requests and are flagged in the Inbox.
- Charts. The weekly summary (runs finished, runs merged, model spend) is one line in the Runs header.
- Search or a command palette: later.

### Placeholder data until Phases 2–3

The shell and home are built before tasks, pull requests and runs exist. Until each entity lands:

- Placeholder data comes from `Workspace::PlaceholderData`, is available only through explicit development previews and is labelled in the UI as preview data.
- No models, tables or migrations are created for PullRequest, AgentRun or RunEvent ahead of their phase. Tasks are implemented in Phase 2; agent identities are assignable, while agent execution remains Phase 3.
- Each block switches to real data in the phase that introduces it, and its placeholder is deleted then. Repositories, tokens and model keys use real data as soon as they exist.

## First milestone: Meelting hosts itself

The milestone is done when Meelting's own repository lives in Meelting and a real task ends in a pull request generated by an agent and merged there. It is the shortest path to the success criterion, because from then on every improvement is developed inside the product.

In scope:

- Users, authentication and personal access tokens.
- Repositories with push and clone over HTTPS, a file browser, commit history and diffs.
- Tasks, and pull requests between branches of the same repository, with comments and merge.
- One agent (OpenCode headless with DeepSeek) that takes a task, works in a sandbox and opens an explained pull request.
- Live agent activity and human approval before the pull request is opened.
- Project Memory v0: `.project/` read by the agent at the start of every task.
- The navigation sidebar and the Inbox home described above.

Out of scope:

- SSH, forks, organizations, fine-grained permissions, built-in CI/CD, notifications.
- Own agent runtime, parallel agents and specialized agents.
- Public instance.
- Merge strategies other than merge commit, and conflict resolution with conflict markers in the UI. Web edits report a conflict and keep the typed text instead.
- Cancelling a running run, retrying a rejected run with feedback, and a command palette.


## First milestone roadmap

Five sequential phases; each ends with something usable. No dates: weekly hours are intentionally not fixed.

### Phase 0 — Foundations

Done when: `docker compose up` starts the app from a clean checkout.

- [x] Agree on technical conventions with David (defined in `CLAUDE.md`)
- [x] Rails 8 app with Hotwire, PostgreSQL and Solid Queue (initial scaffold committed)
- [x] Users with the Rails 8 authentication generator, plus personal access tokens
- [x] Docker Compose for self-hosting
- [x] Public repository with AGPL-3.0 license, README, contribution guide and DCO

### Phase 1 — Minimal Git hosting

Done when: Meelting's own repository can be pushed, cloned and browsed on a self-hosted Meelting instance.

The hosting features are implemented. The remaining acceptance check is to run that workflow with Meelting's own repository on the target instance. Phase 2 adds repository tasks and pull requests.

- [x] Navigation sidebar and Inbox home with placeholder data (see "Authenticated home and navigation")
- [x] Create bare repositories on disk
- [x] License on repository creation and license detection: "Add a license" selector on the new repository form (13 licenses from `licensee`), an "Initial commit" with `LICENSE` built with git plumbing, and the detected license shown in the Code view and above a recognized license file (see the "License templates and detection" decision)
- [x] Push and clone over HTTPS with a token (`git http-backend`) at `/:username/:slug.git`. The Rails wrapper calls `Repository#record_push` after a successful push: it sets `pushed_at`, and when the repository has no branches it points `default_branch` at the first pushed branch, so the repository page stops showing its empty state
- [x] File browser with syntax highlighting, Markdown previews, file search, branch navigation, commit history, commit snapshots and per-commit diffs. See [repository commit navigation](repository-commit-navigation.md).
- [x] Model key settings for the six supported providers with encrypted storage and validation on save

### Phase 2 — Tasks and pull requests

Done when: a pull request is merged without leaving Meelting.

- [x] Tasks with title, description, status, assignment to a person or agent, priority, shared labels and comments
- [x] Pull requests between branches of the same repository, with diff and general comments
- [x] Merge commit from the UI (`git merge-tree` + `git commit-tree`, per-repository lock)
- [x] Point the empty Inbox action to the owner's Tasks

Phase 2 is complete. The team verified pull request creation, merging and reverting on the target Meelting instance.

### Phase 3 — First agent: task to pull request

Tasks are now scoped to their owner, with a repository filter for navigation. See the [task ownership design](agent-task-execution.md#task-ownership-and-navigation).

Done when: a real Meelting task ends in a pull request generated by the agent and merged.

- [x] Define sandbox network policy: allow DeepSeek, Meelting and explicitly approved dependency registries. Deny other outbound destinations.
- [x] Choose a local proxy to keep the user's DeepSeek key outside the agent container.
- [x] Implement the proxy and authenticate each run with a short-lived credential scoped to that run.
- [x] Run OpenCode in Docker against one pinned repository snapshot and persist the proposed patch, summary and test results.
- [ ] Docker sandbox per run with isolated copies of authorized repositories and no host secrets
- [ ] OpenCode headless inside the sandbox, using the user's DeepSeek API key
- [ ] Live activity with Turbo Streams: what it reads, what it edits, which commands it runs
- [x] Require human approval before publishing a tested single-repository proposal and opening its labeled pull request
- [ ] Publish a labeled pull request in each changed repository and show all linked pull requests and an implementation summary on the task
- [ ] Support manual or automatic merge per repository. Gate automatic merge on required CI checks, approvals and cross-repository dependencies
- [ ] Inbox "Approve", "Merge" and "Failed" items, "In progress" and sidebar counts use real data, updated live

### Phase 4 — Project Memory v0

Done when: the agent cites the decision or convention it followed in a pull request.

- [ ] `.project/` format defined and documented
- [ ] `AGENTS.md` generated block, and a `CLAUDE.md` that imports it
- [ ] Indexing in PostgreSQL through a post-receive hook
- [ ] The agent proposes changes to `.project/` inside its pull requests

## After the first milestone

The order is reviewed at the end of each stage, based on daily use.

1. **Open agents.** Own Ruby runtime with RubyLLM (any provider, including local models), a Codex adapter, and per-agent permissions: which repositories, which tools, what requires approval.
2. **Multi-agent collaboration.** Specialized agents (reviewer, security, QA, documentation), parallel runs, task dependencies, and shared discoveries through memory.
3. **Complete forge.** SSH (first candidate for a Go service), forks, organizations, fine-grained permissions and CI.
4. **Public instance.** Sign-up, per-user compute limits and protection against sandbox abuse.
5. **Ecosystem.** Extensions, third-party agents and shared workflows.

## Non-goals

- A complete GitHub clone before agents work.
- Another GitHub with a chat window.
- A code editor competing with Cursor.
- A model wrapper or a prompt marketplace without real project integration.
- Agents without control or traceability.
- A platform tied to a single AI provider.
- Anything that forces users to abandon Git, or measures success by the amount of code generated.

## Success criteria

The experiment works if Meelting is used daily to develop itself and at least one of David's own projects (for example Veta or Voorder). The second project is a post-milestone goal: the first milestone only requires Meelting to host itself. The evaluation date is not set; a reasonable proposal is 3 months after Phase 0 ends.

Signals to measure from the first agent onward:

| Signal | What it tells us |
| --- | --- |
| Share of tasks assigned to an agent that end in a merged pull request | Whether the agent does useful work |
| Review and correction time per agent pull request | Whether delegating saves time or only moves it |
| How often the agent follows or cites `.project/` | Whether memory changes the outcome |
| AI cost per completed task | Whether the flow is sustainable with BYOK |
| Days per week spent developing inside Meelting | The success criterion itself |

If David is still developing outside Meelting on the evaluation date, that is the experiment's answer.

## Risks and open questions

| Risk | Mitigation |
| --- | --- |
| Getting stuck rebuilding the forge and never reaching agents | Closed scope for the first milestone; everything outside "In scope" waits |
| An agent runs arbitrary code inside the sandbox | One container per run, no host secrets, CPU, memory and time limits, and outbound access limited to approved destinations |
| Prompt injection through task text, comments or repository files makes the agent run harmful commands or leak the API key; the approval gate only covers opening the PR, not what runs in the sandbox | Treat task and repo content as untrusted; limit sandbox egress; use a low-limit key; consider a key-injecting proxy (open decision) |
| The public instance attracts abuse (mining, spam) and compute cost that BYOK does not cover | Launch it after the milestone, with controlled sign-up and per-user limits |
| GitHub and GitLab close the memory gap before Meelting matures | In-repo memory stays useful even then, because any agent can read it |
| Limited maintainer time (solo side project) with no fixed hours or evaluation date | Closed milestone scope; set an evaluation date once pace is known, otherwise the experiment is never judged |
| OpenCode headless output format changes and breaks RunEvents | Isolate parsing in one adapter; pin the CLI version in the sandbox image |
| Placeholder data outlives its phase and hides missing features | One labelled source, deleted in the phase that brings the real data (see "Placeholder data until Phases 2–3") |

Open questions:

- [ ] Evaluation date for the experiment
- [ ] How the sandbox authenticates to clone from Meelting without host secrets (short-lived scoped token?)
- [ ] How a post-receive hook reaches Solid Queue (HTTP callback vs `bin/rails runner`)
- [ ] Exact `.project/` format (frontmatter, decision record fields)
- [ ] Which UI locales ship (all copy goes through i18n per `CLAUDE.md`)
