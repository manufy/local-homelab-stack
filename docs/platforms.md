# Platforms

The stack is developed and tested on macOS (Apple Silicon). Linux works with
minor changes; Windows is supported through WSL2.

| Platform | Status | Notes |
|---|---|---|
| macOS (Apple Silicon) | Tested | OrbStack or Docker Desktop |
| Linux | Partially tested | Ubuntu 26.04: dns, pki and ntfy verified. Docker Engine 20.10+; see port 53 and CA notes |
| Windows | Via WSL2 | Run the stack inside WSL2; native PowerShell is not supported |

## Docker

- macOS: OrbStack (tested) or Docker Desktop.
- Linux: Docker Engine + Compose v2.
- Windows: Docker Desktop with the WSL2 backend, or Docker Engine inside WSL2.

## DNS

The stack expects `*.$DOMAIN` to resolve to `127.0.0.1` on the host.

- macOS: `/etc/resolver/$DOMAIN` with `nameserver 127.0.0.1`.
- Linux: point the resolver at `127.0.0.1` (systemd-resolved, NetworkManager or
  dnsmasq). If `systemd-resolved` listens on `127.0.0.53:53`, disable the stub
  listener (`DNSStubListener=no`) or bind Technitium to a specific address.
- Windows (WSL2): set the DNS server of the WSL distro or the Windows adapter to
  the WSL host; native Windows DNS is out of scope.

## Trust the CA

- macOS/iOS: `ca.$DOMAIN` → `root-ca.mobileconfig` or Keychain.
- Linux: `sudo cp CA.pem /usr/local/share/ca-certificates/local-homelab.crt && sudo update-ca-certificates`.
- Windows: `certutil -addstore -f Root CA.der` (or import in the certificate manager).
- Android: install from storage as a CA certificate.
- Firefox: import `CA.pem` in its own certificate store.

## Backups

- macOS: `launchd` agents in `contrib/launchd/`.
- Linux: `systemd` timers in `contrib/systemd/`.
- Windows: Task Scheduler running the scripts inside WSL2.

## Linux: bind mount ownership

On native Linux a bind-mounted directory is created as `root:root`, and a
container that runs as a non-root user cannot write to it. On macOS the Docker
VM hides this. OpenBao runs as uid 100, so its data directory needs that owner:

```sh
make dirs     # creates dockerdata/ and fixes the ownership (uses sudo)
```

`make up` runs it for you. By hand:

```sh
sudo chown -R 100:1000 stacks/pki/dockerdata/openbao
```

Without it, `pki-openbao` restarts with
`failed to open bolt file: /openbao/data/vault.db: permission denied`.

## Notifications (macOS)

`scripts/ntfy-mac-notify-message.sh` shows notifications through
[terminal-notifier](https://github.com/julienXX/terminal-notifier), which needs
its own app bundle so macOS can grant the notification permission:

```sh
brew install terminal-notifier
mkdir -p ~/Applications/homelab
cp -R "$(brew --prefix terminal-notifier)/Terminal Notifier.app" \
  ~/Applications/homelab/
```

The script expects it at `~/Applications/homelab/Terminal Notifier.app`; edit
the path in `scripts/ntfy-mac-notify-message.sh` if you keep it elsewhere.

On Linux, `contrib/linux/ntfy-notify.sh` subscribes to the same topics and shows
them with `notify-send` (libnotify); pair it with a systemd user unit. The ntfy
mobile app is also an option.

## Paths

Scripts assume `$HOME/dev/stacks` and `$HOME/dev/homelab`. On Windows/WSL2 use
the Linux home; on native Windows the scripts are not supported.

The `openwebui-*` scripts target the native macOS app and its data directory
(`~/Library/Application Support/open-webui`). If you run Open WebUI in a
container, point them at that container's data directory instead.

## Port conflicts

- 53: `systemd-resolved` (Linux) or Internet Connection Sharing (Windows).
- 80/443: IIS, Skype, or another web server.
- 81: another admin panel.
