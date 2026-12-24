# contrib

Schedulers for the scripts. They are **examples**: replace `YOURUSER` and the
repository path before installing, and check that `make` and `docker` are on the
`PATH` of the user that runs them.

## macOS (launchd)

| File | Runs | When |
|---|---|---|
| `launchd/com.example.homelab.backup.plist` | `make backup` | daily, 03:30 |
| `launchd/com.example.homelab.pki-renew.plist` | `make renew` | daily, 04:00 |
| `launchd/com.example.homelab.pki-unseal.plist` | `make unseal` | at login, every 5 min |
| `launchd/com.example.homelab.ntfy-notify.plist` | `scripts/ntfy-mac-notify.sh` | always (KeepAlive) |

Install one:

```sh
sed "s|YOURUSER|$USER|g" contrib/launchd/com.example.homelab.backup.plist \
  > ~/Library/LaunchAgents/com.example.homelab.backup.plist
launchctl load ~/Library/LaunchAgents/com.example.homelab.backup.plist
```

Check and remove:

```sh
launchctl list | grep homelab
launchctl unload ~/Library/LaunchAgents/com.example.homelab.backup.plist
```

Logs go to `~/Library/Logs/homelab-*.log`.

## Linux (systemd)

| Unit | Runs | When |
|---|---|---|
| `homelab-backup.timer` | `make backup` | daily, 03:30 |
| `homelab-pki-renew.timer` | `make renew` | daily, 04:00 |
| `homelab-pki-unseal.timer` | `make unseal` | 2 min after boot, then every 5 min |

```sh
sudo cp contrib/systemd/homelab-*.service contrib/systemd/homelab-*.timer \
  /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now homelab-backup.timer homelab-pki-renew.timer \
  homelab-pki-unseal.timer
```

The units run as `YOURUSER` (they need the Docker socket and your `$HOME`).
Check with `systemctl list-timers 'homelab-*'` and
`journalctl -u homelab-backup.service`.

## Notes

- `pki-unseal` is only useful with Shamir unsealing: it reads the shares from
  `~/.secrets/pki/`. If you move to auto-unseal, drop it.
- `ntfy-notify` on macOS bridges `kuma`/`updates` to Notification Center. On
  Linux use `contrib/linux/ntfy-notify.sh` (ntfy subscribe + `notify-send`) or
  the ntfy mobile app.
- Backups contain secrets (unseal shares, root token, `.env`). Keep the
  destination on an encrypted disk.
