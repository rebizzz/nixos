# Secrets

Encrypted with `sops-nix` + `age` (`.sops.yaml`). Key lives at `/persistent/etc/sops/age/keys.txt` (`root:root` 0600 — keep an offline backup on USB, losing it makes `secrets.yaml` unrecoverable).

## Editing secrets

```bash
export SOPS_AGE_KEY_FILE=/persistent/etc/sops/age/keys.txt
sudo -E sops secrets/secrets.yaml
```

If `.sops.yaml` recipients changed, run `sudo -E sops updatekeys secrets/secrets.yaml`.

## Changing a user password

```bash
nix-shell -p mkpasswd --run 'mkpasswd -m sha-512'
```

Paste the hash into `user_password_<host>` in `secrets/secrets.yaml`, then `just switch`. (`root` login is locked with `hashedPassword = "!"` in `modules/nixos/core/user.nix`.)
