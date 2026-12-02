# Meelting

An open source, self-hostable code collaboration platform where humans and AI agents understand, build and maintain software together.

Meelting keeps the project's knowledge in the repository (decisions, conventions and constraints as versioned Markdown), lets you control what each agent may do, and records everything an agent does.

> **Status:** early experiment. Phase 2 is complete. Repository tasks are implemented, and pull request creation, merging and reverting have been verified on the target instance. Phase 3 will run OpenCode in Docker with restricted network access and a local proxy that keeps the DeepSeek key outside the agent container. See [`docs/product.md`](docs/product.md) for the vision, decisions and roadmap.

## Run locally without Docker

Install the Ruby version in [`.ruby-version`](.ruby-version), Bundler, PostgreSQL,
Git 2.38 or later, and the OpenSSH client (`ssh-keygen`). Start PostgreSQL and make sure your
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
the same OS user and Ruby installation that run Rails. Run this setup once per
machine and repeat it if you move the checkout or change the Ruby executable:

```sh
sudo bin/setup-native-ssh "$(id -un)" "$(ruby -rrbconfig -e 'print RbConfig.ruby')"
```

From the project directory, start the local listener whenever you need Git over
SSH:

```sh
script/ssh
```

The script uses `sudo` to start OpenSSH with
`/etc/meelting-ssh/sshd_config`. It runs in the foreground and prints logs in
the terminal. Keep that terminal open while using Git over SSH and press
Ctrl+C to stop the listener. With Cloudflare Tunnel on this Mac, the
published SSH route should point to `ssh://localhost:2222`.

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

## Use Cloudflare Tunnel

You need a domain managed by Cloudflare and a running `cloudflared` connector
on the machine hosting Meelting. Use an existing tunnel or create one under
**Networking → Tunnels** and follow the connector installation instructions.
The examples use `example.com` and assume the connector runs on the host,
outside any containers. [Cloudflare Tunnel setup guide](https://developers.cloudflare.com/tunnel/get-started/)

### Publish the web app and Git over HTTPS

1. Run Meelting on a free port. For local development, set
   `RAILS_DEVELOPMENT_HOSTS=meelting.example.com` so Rails accepts the public
   hostname, then start or restart with `PORT=4000 bin/dev`. With Compose, set
   `PORT=4000` in `.env` and run `docker compose up -d`. For native production,
   use `-p 4000` when starting Rails. In either production setup, set
   `APP_HOST=meelting.example.com` and `FORCE_SSL=true`.
2. In the tunnel, select **Routes → Add route → Published application**.
   Set the hostname to `meelting.example.com`, leave **Path** empty, select
   **HTTP** as the service type, and enter `127.0.0.1:4000` as the service URL.
   Cloudflare serves HTTPS to visitors and forwards requests to Rails over HTTP.
3. Open `https://meelting.example.com` and use **Clone → HTTPS** to copy a
   repository URL.

If Rails returns `403 Blocked hosts`, check the development hostname setting
and restart Rails. If your checkout reads `PUBLIC_URL` into `config.hosts` in
`config/environments/development.rb`, set
`PUBLIC_URL=https://meelting.example.com` in `.env`.
If Cloudflare returns `502`, check that the configured
origin responds from the connector host with `curl -I http://127.0.0.1:4000`.

### Publish Git over SSH

1. Start the [native OpenSSH listener](#enable-native-git-over-ssh) or the
   [Compose SSH service](#run-with-docker-compose). Both use port `2222` by
   default. Keep the host key fingerprint handy for the first connection.
2. Add a second **Published application** to the same tunnel. Set the hostname
   to `ssh-meelting.example.com`, leave **Path** empty, select **SSH**, and
   enter `127.0.0.1:2222` as the service URL. You can protect this hostname with
   a Cloudflare Access policy for your team.
   [Cloudflare SSH setup guide](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/use-cases/ssh/ssh-cloudflared-authentication/)
3. Set the clone endpoint in `.env` and restart Rails:

   ```dotenv
   MEELTING_SSH_HOST=ssh-meelting.example.com
   MEELTING_SSH_USER=your-os-user
   MEELTING_SSH_PORT=22
   ```

   For native OpenSSH, use the OS account passed to `bin/setup-native-ssh`.
   The native listener stays on `2222` while Rails advertises the default SSH
   port for clients using the proxy. With Compose, use the default user
   `git` and keep `MEELTING_SSH_PORT=2222` to match the published host port,
   then apply the settings with `docker compose --profile ssh up -d`.
4. On each client, install `cloudflared` and add this entry to `~/.ssh/config`:

   ```sshconfig
   Host ssh-meelting.example.com
       ProxyCommand cloudflared access ssh --hostname %h
   ```

5. Add the client's public key in **Settings → SSH keys**. Test the connection
   with `ssh -T your-os-user@ssh-meelting.example.com` (use `git` for Compose).
   Compare the server fingerprint on first connection. Meelting confirms
   successful authentication with `SSH authentication succeeded`.
6. Copy the SSH URL from **Clone**. With the proxy configured, Git also accepts
   the short form below. Replace `owner/repository` with the repository path
   shown in Meelting and use the same SSH user as in the previous step.

   ```sh
   git clone your-os-user@ssh-meelting.example.com:owner/repository.git
   ```

If you get `Permission denied (publickey)`, check that the key SSH offers is
registered in the Meelting account that has access to the repository.

#### Troubleshoot `websocket: bad handshake`

For local macOS where Rails and `cloudflared` run on the same Mac, the Cloudflare
route `ssh://localhost:2222` points to the dedicated Meelting OpenSSH listener
on that Mac. The listener uses port `2222`; `MEELTING_SSH_PORT=22` makes Rails
advertise port `22` to Git clients using the Cloudflare proxy.

Start the listener in a terminal on the Mac and leave it running:

```sh
script/ssh
```

In another terminal, verify the port and test local SSH authentication:

```sh
nc -vz 127.0.0.1 2222
ssh -T -p 2222 notry34@localhost
```

If `nc` reports `Connection refused`, the listener is not running. Check its
configuration, then start it again:

```sh
sudo /usr/sbin/sshd -t -f /etc/meelting-ssh/sshd_config
script/ssh
```

Once local SSH authentication succeeds, retry through the Cloudflare hostname:

```sh
ssh -T notry34@ssh-meelting.treecker.com
```

If the local test succeeds but the proxied test still reports
`websocket: bad handshake`, inspect the local `cloudflared` logs and the
Cloudflare Access application's SSH settings; an enabled **Binding Cookie**
can cause this handshake error.

## Contributing

Read [`CONTRIBUTING.md`](CONTRIBUTING.md). Commits must be signed off under the [DCO](DCO).

## License

[AGPL-3.0](LICENSE).
