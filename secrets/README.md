# Secrets

Encrypted with `sops-nix` + `age` (`.sops.yaml`). Key lives at `/persistent/etc/sops/age/keys.txt` (`root:root` 0600 — keep an offline backup on USB, losing it makes `secrets.yaml` unrecoverable).

## Editing secrets

```bash
just secret
sudo -E sops secrets/secrets.yaml
```

If `.sops.yaml` recipients changed, run `sudo -E sops updatekeys secrets/secrets.yaml`.

## Changing a user password

```bash
nix-shell -p mkpasswd --run 'mkpasswd -m sha-512'
```

Paste the hash into `user_password_V15` (or the key set in `myConfig.user.passwordSecret`) in `secrets/secrets.yaml`, then `just switch`. (`root` login is locked via `users.mutableUsers = false` with no root password configured.)
