import base64
import json
import os
from pathlib import Path
import re
import subprocess

REPOSITORY = "presire/hazkey-community"
ROOT = Path(__file__).resolve().parents[1]
RELEASE_FILE = ROOT / "packages/release.json"
SRI_HASH = r"sha256-[A-Za-z0-9+/]{43}="


def gh_api(endpoint, *args):
    return subprocess.check_output(
        ["gh", "api", f"repos/{REPOSITORY}/{endpoint}", *args], text=True
    ).strip()


def nix_output(*args):
    env = os.environ.copy()
    env.pop("GH_TOKEN", None)
    env.pop("GITHUB_TOKEN", None)
    return subprocess.check_output(["nix", *args], cwd=ROOT, env=env, text=True)


def debian_hashes(release, version):
    assets = {asset["name"]: asset for asset in release["assets"]}
    hashes = {}
    for arch in ("amd64", "arm64"):
        name = f"fcitx5-hazkey-community_{version}-1.trixie_{arch}.deb"
        asset = assets.get(name)
        if not asset or asset["state"] != "uploaded":
            raise ValueError(f"Release asset is missing or incomplete: {name}")
        digest = re.fullmatch(r"sha256:([0-9a-f]{64})", asset.get("digest") or "")
        if not digest:
            raise ValueError(f"Release asset has no SHA-256 digest: {name}")
        hashes[arch] = "sha256-" + base64.b64encode(
            bytes.fromhex(digest[1])
        ).decode("ascii")
    return hashes


def main():
    current = json.loads(RELEASE_FILE.read_text())
    release = json.loads(gh_api("releases/latest"))
    tag = release["tag_name"]
    match = re.fullmatch(r"v([0-9]+\.[0-9]+\.[0-9]+)-community", tag)
    if not match:
        raise ValueError(f"Unexpected release tag: {tag!r}")
    version = match[1]
    if tuple(map(int, version.split("."))) <= tuple(map(int, current["version"].split("."))):
        print(f"Already up to date with {tag}.")
        return

    hashes = debian_hashes(release, version)
    revision = gh_api(f"commits/{tag}", "--jq", ".sha")
    if not re.fullmatch(r"[0-9a-f]{40}", revision):
        raise ValueError(f"Invalid upstream commit: {revision!r}")
    source = json.loads(nix_output("flake", "prefetch", "--json", f"github:{REPOSITORY}/{revision}"))
    resolved = Path(source["storePath"]) / "hazkey-server/Package.resolved"
    swiftpm_output = nix_output(
        "shell", "--inputs-from", "path:" + str(ROOT), "nixpkgs#prefetch-swiftpm-deps",
        "--command", "prefetch-swiftpm-deps", str(resolved),
    )
    swiftpm_hashes = re.findall(f"^{SRI_HASH}$", swiftpm_output, re.MULTILINE)
    if len(swiftpm_hashes) != 1 or not re.fullmatch(SRI_HASH, source["hash"]):
        raise ValueError("Could not determine the source and SwiftPM dependency hashes")

    updated = {
        "version": version,
        "revision": revision,
        "sourceHash": source["hash"],
        "debianHashes": hashes,
        "swiftpmHash": swiftpm_hashes[0],
    }
    RELEASE_FILE.write_text(json.dumps(updated, indent=2) + "\n")
    print(f"Updated to {tag} ({revision}).")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, subprocess.CalledProcessError) as error:
        raise SystemExit(str(error)) from None
