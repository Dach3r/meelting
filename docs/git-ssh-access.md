# Git access over SSH

## Goal

Allow each account to register an SSH public key once and use it to clone, fetch, and push to all repositories that account can access. SSH is the preferred Git transport when configured. HTTPS remains available with a reusable account access token that grants the required Git scopes.

## Account SSH keys

Add an **SSH keys** section to account settings. An authenticated user can add, list, and revoke their own keys. Store the key name, public key, SHA-256 fingerprint, and owning user. Enforce fingerprint uniqueness in PostgreSQL so the same key cannot be attached to multiple accounts.

Validate public keys with `ssh-keygen` and accept Ed25519, ECDSA, and RSA formats. Do not store private keys. Show localized validation errors in English and Spanish. Scope all reads and revocations through the signed-in account. Revocation must prevent the key from starting any new SSH command.

## SSH authentication and Git command handling

Run OpenSSH with `AuthorizedKeysCommand` configured to query the Rails application for a registered key. OpenSSH performs the public-key challenge, while the helper returns a restricted authorized-key entry that forces the Git command dispatcher and disables interactive shell access, TTY allocation, and forwarding.

The dispatcher must accept only `git-upload-pack` and `git-receive-pack`. Parse and validate the requested repository path as `username/repository.git`, resolve it through the database, and use the configured Git storage root. Never evaluate the client command in a shell. Recheck that the key is active for each command.

Apply existing repository permissions: owners can read and write their active repositories, and other authenticated accounts can read public repositories. Deny writes by non-owners, reads of private repositories by non-owners, and access to archived repositories. Serialize SSH pushes with the same per-repository lock used by Smart HTTP. After a successful push, call `record_push` so activity timestamps and the default branch stay current.

## User interface and HTTPS

Add an SSH/HTTPS selector to the clone menu and to the empty-repository push instructions. Show SSH clone URLs in the form `ssh://git@host:2222/username/repository.git`, using the configured host and port. Link to SSH key settings and provide the `git remote set-url origin …` command for existing clones.

For HTTPS pushes, replace repository-specific token generation with a link to account access tokens. Explain that a single account token with `git_read` and `git_write` scopes works across the account's repositories. Preserve authentication compatibility for tokens already issued.

Only show SSH instructions when an SSH host is configured. Use localized copy in English and Spanish.

## Deployment

Add an optional OpenSSH service to Docker Compose. It must share the Rails database and repository storage volume, and use a separate persistent volume for its host key. Configure `MEELTING_SSH_HOST` and `MEELTING_SSH_PORT`, defaulting the port to `2222`. Document service startup, host-key fingerprint verification, and a basic `ssh -T` connectivity check.

The service must run with a dedicated unprivileged Git account. The authorized-keys helper must be root-owned and not writable by group or other users, as required by OpenSSH. Ensure the Rails application and SSH command process use compatible file ownership and permissions for bare repositories and lock files.

## Data changes and compatibility

Add an SSH keys table with a user foreign key, display name, public key, fingerprint, and timestamps. Add a unique index on the fingerprint and an index on the user foreign key. Existing repositories and access tokens require no data migration. SSH remains optional until the instance configures its host.

## Verification

- Verify key creation, listing, revocation, invalid-key rejection, duplicate-key rejection, and account isolation.
- Use real Git and OpenSSH clients to clone and push to multiple repositories using one key, including an initial push that selects the default branch.
- Verify revoked keys, non-owner writes, private repository reads by non-owners, archived repositories, and commands outside the Git protocol are denied.
- Verify SSH and HTTP pushes share a repository lock and successful SSH pushes update repository activity and default-branch metadata.
- Verify host-key persistence after recreating the SSH container and confirm existing HTTPS tokens continue to work.
- Verify SSH clone and push instructions, the remote URL update command, account token guidance, and localized English and Spanish copy.

## Enable SSH in Docker Compose

Set `MEELTING_SSH_HOST` to the DNS name or IP address Git clients use to reach the
instance. Set `MEELTING_SSH_PORT` to the published TCP port if it differs from
`2222`. Open that TCP port on the host or firewall, then start the services:

```sh
docker compose --profile ssh up -d --build
```

The web container prepares the shared PostgreSQL database before the SSH service
starts. Both containers use the same repository volume, and the web process and
the unprivileged `git` account use UID and GID 1000 so both can update repositories
and acquire the same lock files. The SSH container stores its Ed25519 host key in
the `ssh_host_keys` volume. Keep that volume when recreating the service or restoring
the instance so clients continue to see the same host identity.

From the Compose host, read the trusted host fingerprint:

```sh
docker compose exec ssh ssh-keygen -l -E sha256 -f /var/lib/meelting-ssh/ssh_host_ed25519_key.pub
```

Add your **public** key under **Settings → SSH keys**, then connect from a client.
Compare the fingerprint shown by OpenSSH with the trusted fingerprint before
accepting it:

```sh
ssh -T -p 2222 git@git.example.com
```

A registered key receives a message confirming authentication. The command
exits with status 1 because this account only serves Git commands. Use the clone
menu to copy the SSH URL or the `git remote set-url origin` command for a clone
you already have. To test an SSH connection with a specific private key on your
client, add `-o IdentitiesOnly=yes -i ~/.ssh/id_ed25519` to the command.

HTTPS remains available through the clone menu. Use an account access token
with `git_read` and `git_write` to clone, fetch, and push across repositories
you own. When Git prompts for a password, enter the token.

## Run OpenSSH natively

Install Git and the OpenSSH client and server. Run Rails and the SSH Git commands
as the same unprivileged OS account so they use identical ownership for bare
repositories and lock files. On a shared server, provision a dedicated account
and group for Meelting, for example `git`, with a functional login shell and a
home directory. OpenSSH must recognize that account as unlocked for public-key
authentication. The Meelting listener disables password authentication.

Prepare Rails first using the [local development setup](../README.md#run-locally-without-docker)
or the [native production setup](../README.md#run-in-production-without-docker).

Install the dedicated listener with the checkout's absolute Ruby path. For example,
on Linux with a dedicated `git` account and a public listener:

```sh
sudo bin/setup-native-ssh git /usr/local/bin/ruby 2222 0.0.0.0 production
```

The optional arguments are the port (default `2222`), listen address (default
`127.0.0.1`), and Rails environment (default `development`). The installer uses
`/etc/meelting-ssh` for the configuration, root-owned helper, and persistent host
key. It leaves the system's default SSH service alone, preserves the key and
environment file on reruns, and checks the generated configuration with
`sshd -t`.

Both processes can pick up the checkout's Rails `.env` file. If Rails receives
database, encryption, storage, or Bundler settings only from its service manager,
copy the applicable variables into `/etc/meelting-ssh/environment.json` as a JSON
object with string values, or move the shared settings into the checkout's
`.env`. OpenSSH starts its helper with a minimal environment. In either case,
give both processes the same `MEELTING_GIT_ROOT` if you override the default
`storage/repositories`. On the **web** process, set `MEELTING_SSH_HOST` to the
address clients use, `MEELTING_SSH_PORT` to the listen port, and
`MEELTING_SSH_USER` to the selected OS account (default `git`). Restart Rails
after changing these options.

Run the listener in the foreground on macOS or Linux:

```sh
sudo /usr/sbin/sshd -D -e -f /etc/meelting-ssh/sshd_config
```

On Linux with systemd, you can run the same listener persistently:

```sh
sudo install -m 0644 config/ssh/meelting-sshd.service /etc/systemd/system/meelting-sshd.service
sudo systemctl daemon-reload
sudo systemctl enable --now meelting-sshd
```

Read the trusted host fingerprint with
`ssh-keygen -l -E sha256 -f /etc/meelting-ssh/ssh_host_ed25519_key.pub`.
After adding an account key in Meelting, use
`ssh -T -p 2222 git@git.example.com`, substituting your account and host.
The authentication message and exit status 1 indicate that the connection
succeeded and the listener only serves Git commands.
