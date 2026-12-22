#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Register the maintainer of this repository at the TRX64U MultiCore registry (MultiCore T239.4.5 D12). Run it once in every repository you publish
from, on your machine, in your own fork (or copy) of the example; it needs the GitHub CLI `gh`, logged in, and `ssh-keygen`.

    python3 tools/register.py                   makes your signing key, or takes the one it stored before
    python3 tools/register.py --key FILE        takes the private key in FILE (no passphrase; FILE.pub is not needed)
    python3 tools/register.py --new-key         replaces the registered key by a new one: afterwards run the script in your other repositories too

The registry knows one signing key per account. Every repository of the account signs with the same one.

1. checks that `gh` is logged in and that this repository is not the example itself;
2. takes the key of --key, else the stored one (~/.config/trx64mc/registry_ed25519,
   the file `trx64mc-cli register` uses too), else makes an ed25519 key and offers to store it there. When your account is
   registered with another key it stops: a new key would shut out your other repositories (--new-key does it on purpose);
3. opens GitHub's page for a new classic token with the scopes public_repo and workflow filled in, and reads the token you paste (not shown, not stored
   anywhere but in the secret);
4. sets the repository secrets REGISTRY_TOKEN and REGISTRY_SSH_KEY and the repository variable REGISTRY_SSH_PUB;
5. sets [registry] publish = true and maintainer = <your login> in trx64.toml, the registry's current name included (you commit that);
6. when the registry does not know the key yet: starts the registration workflow, which opens the pull request that adds your login and public key to
   the registry's maintainers.toml (once per account: a new core or a second repository needs no registration).
"""
import argparse
import getpass
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.parse
import urllib.request
import webbrowser

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, "ci"))
import registry_register  # noqa: E402
import trx64cfg  # noqa: E402

THE_EXAMPLE = ("trx64-mc/core-example", "jondalar/trx64u-mc-coreexample")
WORKFLOW = "registry-register.yml"
REGISTRY_HEADER = re.compile(r"^\s*\[registry\]\s*(#.*)?$")


def die(msg):
    raise SystemExit("register: " + msg)


def gh(args, stdin=None, check=True):
    r = subprocess.run(["gh"] + args, input=stdin, capture_output=True, text=True, cwd=ROOT)
    if check and r.returncode != 0:
        die("gh %s: %s" % (" ".join(args[:2]), r.stderr.strip() or r.stdout.strip()))
    return r


def set_registry_keys(text, maintainer):
    """trx64.toml's text with publish = true and maintainer = "<login>" in [registry]; comments and every other line stay."""
    lines = text.splitlines(keepends=True)
    start = next((n for n, ln in enumerate(lines) if REGISTRY_HEADER.match(ln)), None)
    if start is None:
        return text + ("" if text.endswith("\n") or not text else "\n") + '\n[registry]\npublish = true\nmaintainer = "%s"\n' % maintainer
    end = next((n for n in range(start + 1, len(lines)) if lines[n].lstrip().startswith("[")), len(lines))
    want = {"publish": "publish = true\n", "maintainer": 'maintainer = "%s"\n' % maintainer}
    for n in range(start + 1, end):
        for k in want:
            if want[k] and re.match(r"^%s\s*=" % k, lines[n]):
                lines[n], want[k] = want[k], None
    at = start + 1
    for k, v in want.items():
        if v:
            lines.insert(at, v)
            at += 1
    return "".join(lines)


def key_file():
    """Where trx64mc-cli keeps the account's signing key (its `register` and `publish`): both use the same file."""
    return os.environ.get("TRX64MC_REGISTRY_KEY") or os.path.join(
        os.environ.get("XDG_CONFIG_HOME") or os.path.join(os.path.expanduser("~"), ".config"), "trx64mc", "registry_ed25519")


def public_key(path, comment):
    """The public key of a private key file on one line; dies when the file is no key or has a passphrase (the pipeline signs unattended)."""
    if not os.path.isfile(path):
        die("no key file %s" % path)
    r = subprocess.run(["ssh-keygen", "-y", "-P", "", "-f", path], capture_output=True, text=True)
    if r.returncode != 0:
        die("%s is no private key without a passphrase: %s" % (path, (r.stderr.strip().splitlines() or ["ssh-keygen failed"])[-1]))
    return " ".join(r.stdout.split()[:2] + [comment])


def same_key(a, b):
    """Two public keys are the same: type and key count, the comment does not."""
    return bool(a) and bool(b) and a.split()[:2] == b.split()[:2]


def registered_key(maintainers, login):
    """The key the registry has for the login, "" when it has none."""
    return registry_register.find(maintainers, login) or ""


def conflict(registered, pub, new_key, stored):
    """Why this run must stop before it sets anything, or None. registered: the registry's key of the account ("" = none); pub: the key this run would
    use, None when it would make one."""
    if not registered or same_key(registered, pub) or new_key:
        return None
    have = ("the key you gave or stored is another one" if pub else "there is no key at %s" % stored)
    return ("your account is registered with a signing key already, and %s.\n"
            "%s"
            "  Your other repositories sign with the registered key. Take that one:  python3 tools/register.py --key FILE\n"
            "  If it is lost:  python3 tools/register.py --new-key  makes a new one, and the registry replaces the old one. Until you have run\n"
            "  python3 tools/register.py  in each of your other repositories too, their releases wait for the registry's team."
            % (have, "  If you have just replaced the key: run this again when that pull request at the registry is merged.\n" if pub else ""))


def store_key(priv_file, pub, dest, ask=input):
    """Offers to store a new private key for the next repository. True when it was stored."""
    print("register: every core repository of your account signs with this same key.")
    try:
        answer = ask("Store it on this computer as %s for your next repository? [Y/n] " % dest).strip().lower()
    except EOFError:
        answer = ""
    if answer not in ("", "y", "yes"):
        print("register: not stored. A second repository then needs a new key (--new-key).")
        return False
    os.makedirs(os.path.dirname(dest), mode=0o700, exist_ok=True)
    fd = os.open(dest, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, "w") as f:
        f.write(open(priv_file).read())
    with open(dest + ".pub", "w") as f:
        f.write(pub + "\n")
    print("register: stored as %s. Keep it private, and keep a copy." % dest)
    return True


def scopes_ok(header):
    """The X-OAuth-Scopes header of a classic token: public_repo, or repo (which holds it), and workflow are among the scopes. workflow lets
    the maintainer's fork of the registry follow a change of the registry's workflow files (registry #26 item 12)."""
    have = {s.strip() for s in (header or "").split(",")}
    return ("public_repo" in have or "repo" in have) and "workflow" in have


def whoami(token):
    """(login, X-OAuth-Scopes header) of a token, from GET /user."""
    base = os.environ.get("GITHUB_API_URL", "https://api.github.com").rstrip("/")
    req = urllib.request.Request(base + "/user", headers={"Authorization": "Bearer " + token, "Accept": "application/vnd.github+json",
                                                          "User-Agent": "trx64-core-register"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)["login"], r.headers.get("X-OAuth-Scopes", "")


def token_url(repo):
    return "https://github.com/settings/tokens/new?" + urllib.parse.urlencode({"scopes": "public_repo,workflow", "description": "TRX64 registry (%s)" % repo})


def main(argv):
    ap = argparse.ArgumentParser(description="Register at the TRX64U MultiCore registry, once in every repository you publish from.")
    ap.add_argument("--key", metavar="FILE", help="take this private key (no passphrase) instead of the stored one")
    ap.add_argument("--new-key", action="store_true", help="replace the registered key: by a new one, or by the one of --key")
    a = ap.parse_args(argv)
    if shutil.which("gh") is None or shutil.which("ssh-keygen") is None:
        die("the GitHub CLI `gh` and `ssh-keygen` are wanted")
    if gh(["auth", "status"], check=False).returncode != 0:
        die("`gh` is not logged in: run `gh auth login`")
    login = gh(["api", "user", "--jq", ".login"]).stdout.strip()
    repo = gh(["repo", "view", "--json", "nameWithOwner", "--jq", ".nameWithOwner"]).stdout.strip()
    if not repo or repo.lower() in THE_EXAMPLE:
        die("run this in your own fork or copy of the example, not in the example itself")
    print("register: %s registers at the registry from the repository %s (one key for every repository of this account)" % (login, repo))
    reg = trx64cfg.load(strict=True)[0]["registry"]["repository"]
    registered = registered_key(gh(["api", "-H", "Accept: application/vnd.github.raw", "repos/%s/contents/maintainers.toml" % reg]).stdout, login)
    stored = key_file()
    comment = "trx64-registry-" + login
    with tempfile.TemporaryDirectory() as td:
        k = os.path.expanduser(a.key) if a.key else stored
        pub = public_key(k, comment) if a.key or os.path.exists(stored) else None
        why = conflict(registered, pub, a.new_key, stored)
        if why:
            die(why)
        if a.new_key and same_key(registered, pub):      # a stored key that is not the registered one is the new key of a run that did not finish
            die("%s is the registered key. Move it (and its .pub) away first, then run this again." % k)
        if pub is None:
            k = os.path.join(td, "key")
            r = subprocess.run(["ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-C", comment, "-f", k], capture_output=True, text=True)
            if r.returncode != 0:
                die("ssh-keygen: " + r.stderr.strip())
            pub = open(k + ".pub").read().strip()
            kept = store_key(k, pub, stored)
        else:
            kept = True
            print("register: takes the signing key %s" % k)
        priv = open(k).read()
        url = token_url(repo)
        print("register: a page opens in your browser: create the token there (classic, scopes public_repo and workflow, no other scope), copy it.")
        print("          If no page opens: " + url)
        webbrowser.open(url)
        token = getpass.getpass("Paste the token (it is not shown): ").strip()
        if token.startswith("github_pat_"):
            die("that is a fine-grained token: it cannot open a pull request in the registry of another owner. Make a classic one.")
        if not token:
            die("no token")
        try:
            who, scopes = whoami(token)
        except (OSError, ValueError, KeyError):
            die("GitHub does not accept that token")
        if who.lower() != login.lower():
            die("the token is of %s, `gh` is logged in as %s" % (who, login))
        if not scopes_ok(scopes):
            die("the token has the scopes %r: public_repo or workflow is missing. Make a classic token with the scopes public_repo and workflow." % scopes)
        gh(["secret", "set", "REGISTRY_TOKEN", "--repo", repo], stdin=token)
        gh(["secret", "set", "REGISTRY_SSH_KEY", "--repo", repo], stdin=priv)
        gh(["variable", "set", "REGISTRY_SSH_PUB", "--repo", repo, "--body", pub])
    print("register: secrets REGISTRY_TOKEN, REGISTRY_SSH_KEY and variable REGISTRY_SSH_PUB are set in %s; %s" % (repo, "the key stays on this computer" if kept else "the private key is deleted here"))
    p = trx64cfg.path()
    old = open(p).read()
    new = trx64cfg.registry_current(set_registry_keys(old, login))
    if new != old:
        with open(p, "w") as f:
            f.write(new)
    print("register: trx64.toml [registry] publish = true, maintainer = %s: commit and push it (git add trx64.toml)" % login)
    pushed = gh(["api", "-H", "Accept: application/vnd.github.raw", "repos/%s/contents/trx64.toml" % repo], check=False)
    if pushed.returncode != 0 or pushed.stdout != new:
        print("register: trx64.toml here differs from the one in %s on GitHub, and the workflow reads the pushed one (its [registry] settings)." % repo)
        print("          Commit and push trx64.toml%s" % ("." if same_key(registered, pub) else ", then run: gh workflow run %s --repo %s" % (WORKFLOW, repo)))
        if same_key(registered, pub):
            print("register: the registry knows this key: nothing to register. Every v* tag publishes by itself once trx64.toml is pushed.")
        return 0
    if same_key(registered, pub):
        print("register: the registry knows this key: nothing to register. Every v* tag publishes by itself.")
        return 0
    if gh(["workflow", "run", WORKFLOW, "--repo", repo], check=False).returncode != 0:
        gh(["workflow", "enable", WORKFLOW, "--repo", repo], check=False)
        r = gh(["workflow", "run", WORKFLOW, "--repo", repo], check=False)
        if r.returncode != 0:
            die("the registration workflow did not start (%s). Enable Actions in %s, then run: gh workflow run %s --repo %s"
                % (r.stderr.strip(), repo, WORKFLOW, repo))
    print("register: the registration workflow runs now (gh run list --repo %s); it opens the pull request at the registry. After the"
          " team merged it, every v* tag publishes by itself." % repo)
    print("register: another repository: run this script there too. A new token: run it again. A lost or leaked key: --new-key.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
