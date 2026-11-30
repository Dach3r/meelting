# Meelting

An open source, self-hostable code collaboration platform where humans and AI agents understand, build and maintain software together.

Meelting keeps the project's knowledge in the repository (decisions, conventions and constraints as versioned Markdown), lets you control what each agent may do, and records everything an agent does.

> **Status:** early experiment. Phase 0 of the first milestone is in progress. Nothing here is stable yet. See [`docs/product.md`](docs/product.md) for the vision, decisions and roadmap.

## Run locally without Docker

Install the Ruby version in [`.ruby-version`](.ruby-version), Bundler, PostgreSQL,
Git, and the OpenSSH client (`ssh-keygen`). Start PostgreSQL and make sure your
OS account has a matching PostgreSQL login that can create the development and
test databases. For a fresh local PostgreSQL install, create that role as the
database administrator with `createuser --createdb "$(id -un)"`.

```sh
bin/setup
```

This installs dependencies, prepares and seeds the database, and starts Rails
and the Tailwind watcher. Open <http://localhost:3000>. On subsequent runs, use
`bin/dev`. To prepare the project without starting the server, use
`bin/setup --skip-server`. Run tests with `bin/rails test` and lint with
`bin/rubocop`.

### Enable native Git over SSH

Install the OpenSSH **server** on macOS or Linux. From the project directory, use
the same OS user and Ruby installation that run Rails:

```sh
sudo bin/setup-native-ssh "$(id -un)" "$(ruby -rrbconfig -e 'print RbConfig.ruby')"
sudo /usr/sbin/sshd -D -e -f /etc/meelting-ssh/sshd_config
```

Set the matching SSH endpoint in the checkout's `.env` file. Replace
`your-os-user` with the output of `id -un`.

```dotenv
MEELTING_SSH_HOST=localhost
MEELTING_SSH_PORT=2222
MEELTING_SSH_USER=your-os-user
```

In another terminal, start or restart Rails with `bin/dev`.

The dedicated Meelting listener binds to loopback by default on port `2222`.
Add your public key in **Settings → SSH keys**, then run
`ssh -T -p 2222 "$(id -un)@localhost"`. Compare the displayed host fingerprint
with the one printed by the installer. For a persistent Linux service or a
public, native deployment, see the [native OpenSSH guide](docs/git-ssh-access.md#run-openssh-natively).

## Run in production without Docker

Run Rails under a dedicated OS account. Give PostgreSQL a login named
`meelting` that owns the production databases or can create them. Set
`RAILS_ENV=production`, `DATABASE_HOST`, `MEELTING_DATABASE_PASSWORD`,
`SECRET_KEY_BASE`, the three `ACTIVE_RECORD_ENCRYPTION_*` keys, and `APP_HOST`
in the Rails environment. The Compose section below shows how to generate the
secret values.

As the dedicated account, from the checkout:

```sh
bundle install
bin/rails db:prepare
bin/rails assets:precompile
SOLID_QUEUE_IN_PUMA=true bin/rails server -b 127.0.0.1
```

Put a reverse proxy in front of Rails and set `FORCE_SSL=true` when it terminates
TLS. For Git over SSH, use the [native OpenSSH guide](docs/git-ssh-access.md#run-openssh-natively)
to bind a public address and run the listener as a systemd service.

## Run with Docker Compose

Install Docker with the Compose plugin, then copy the environment template:

```sh
cp .env.example .env
```

Set `SECRET_KEY_BASE` (generate it with `openssl rand -hex 64`),
`MEELTING_DATABASE_PASSWORD`, and the three `ACTIVE_RECORD_ENCRYPTION_*` keys
(generate them with `bin/rails db:encryption:init` or with
`openssl rand -hex 16` for each key). Start PostgreSQL and Rails together:

```sh
docker compose up -d --build
```

Open <http://localhost:3000>. Change the published HTTP port with `PORT`.
Set `FORCE_SSL=true` and `APP_HOST` when a reverse proxy terminates TLS in front
of Rails. To also run the OpenSSH container, set `MEELTING_SSH_HOST` to the public
SSH hostname (or `localhost` for local clients), then run:

```sh
docker compose --profile ssh up -d --build
```

See [SSH deployment and host fingerprint verification](docs/git-ssh-access.md#enable-ssh-in-docker-compose).

## Contributing

Read [`CONTRIBUTING.md`](CONTRIBUTING.md). Commits must be signed off under the [DCO](DCO).

## License

[AGPL-3.0](LICENSE).
