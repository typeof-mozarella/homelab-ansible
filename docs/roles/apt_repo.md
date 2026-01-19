# apt_repo

Helper role for third-party apt repositories with a pinned signing key. Not used on its
own: `docker` and `caddy` include it with their values. Both used to have their own copy
of these tasks, with the same bug in both copies.

What it does:

1. downloads the repo key to `apt_repo_key_path` (`/etc/apt/keyrings/<name>.asc`);
2. reads it with `gpg --show-keys --with-colons` and refuses to continue unless the file
   holds **exactly one primary key** and its fingerprint is `apt_repo_key_fingerprint`.
   An extra key next to the right one is a failure too, apt would trust it for this repo.
   Subkeys of the pinned key are fine;
3. writes `/etc/apt/sources.list.d/<name>.sources` (deb822) with `Signed-By` pointing at
   that keyring only;
4. refreshes the apt cache when the source file changed, so the including role can install
   from it right away.

## Variables

| Variable | Default | Notes |
|---|---|---|
| `apt_repo_name` | `""` | file names |
| `apt_repo_key_url` | `""` | |
| `apt_repo_key_fingerprint` | `""` | primary key, 40 hex characters; spaces and lowercase are fine, so it can be pasted from the vendor's docs |
| `apt_repo_key_path` | `/etc/apt/keyrings/<name>.asc` | |
| `apt_repo_uris` / `apt_repo_suites` / `apt_repo_components` | | deb822 fields, components default to `main` |
| `apt_repo_architectures` | `""` | left out of the source when empty |

## Example

```yaml
- name: Docker apt repo
  ansible.builtin.include_role:
    name: apt_repo
  vars:
    apt_repo_name: docker
    apt_repo_key_url: https://download.docker.com/linux/debian/gpg
    apt_repo_key_fingerprint: 9DC858229FC7DD38854AE2D88D81803C0EBFCD88
    apt_repo_uris: https://download.docker.com/linux/debian
    apt_repo_suites: bookworm
    apt_repo_components: stable
```

`get_url` doesn't download over an existing file. When a vendor rotates its key, check
the new fingerprint, update the variable and delete the old keyring file.

## Test

`tests/apt_repo.yml` adds docker's repo with the fingerprint written in blocks of four and
in lowercase, then checks the source file and that `apt-cache policy` sees the repo.

Then the failure cases: the role runs again with a wrong fingerprint and with docker's key
plus a throwaway ed25519 key in one file (served over `file://`). Both have to fail before
a source file is written. The docker and caddy tests only keep the wrong-fingerprint case,
to check that their variables make it through.
