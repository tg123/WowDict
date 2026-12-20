"""Stages one directory per release project (release/projects.json).

    uv run tools/release_stage.py [--out .stage] [--move]

Each pack folder (WowDict_*) goes to exactly one project, decided by its TOC:
wow-index and glossary packs ship with the main addon, every other pack with
the project of its translation language (X-WowDict-Target). Every project
directory gets its own .pkgmeta for the BigWigs packager and a copy of LICENSE.
Prints "slug<TAB>dir<TAB>curse<TAB>hash" per project for the release workflow;
hash covers the project's addon files, so a project whose files did not change
since the last release can be skipped.

Release gate: the main project must ship WowDict/Fonts/WowDict.ttf covering
every character of the addon's own text (check_font); staging fails otherwise.
"""
import argparse
import hashlib
import json
import os
import re
import shutil
import stat
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAIN_KINDS = {"wow-index", "glossary"}


def toc_meta(folder):
    meta = {}
    with open(os.path.join(ROOT, folder, folder + ".toc"), encoding="utf-8-sig") as f:
        for line in f:
            m = re.match(r"## ([\w-]+):\s*(.*?)\s*$", line)
            if m:
                meta[m.group(1)] = m.group(2)
    return meta


def assign(projects, packs):
    """project slug -> sorted list of addon folders."""
    main = next(p for p in projects if p["targets"] is None)
    out = {p["slug"]: [] for p in projects}
    out[main["slug"]].append("WowDict")
    for folder in packs:
        meta = toc_meta(folder)
        kind, targets = meta.get("X-WowDict-Pack"), meta.get("X-WowDict-Target", "")
        if kind in MAIN_KINDS:
            out[main["slug"]].append(folder)
            continue
        owners = [p["slug"] for p in projects
                  if p["targets"] and set(targets.split(",")) & set(p["targets"])]
        if len(owners) != 1:
            sys.exit("%s (target %s) matches %d projects" % (folder, targets, len(owners)))
        out[owners[0]].append(folder)
    for slug in out:
        out[slug].sort(key=lambda f: (f != "WowDict", f))
    return out


def content_hash(root, folders, requires=()):
    """SHA-256 over the relative paths and bytes of every file in folders,
    plus the project's CurseForge dependencies (so changing them re-uploads).
    TOCs still read @project-version@ here, so the release version does not
    change the hash."""
    h = hashlib.sha256()
    if requires:
        h.update(("requires:" + ",".join(requires)).encode("utf-8") + b"\0")
    for folder in folders:
        base = os.path.join(root, folder)
        for dirpath, dirnames, filenames in os.walk(base):
            dirnames.sort()
            for name in sorted(filenames):
                path = os.path.join(dirpath, name)
                rel = os.path.relpath(path, root).replace(os.sep, "/")
                if rel == "WowDict/InGameTests.lua":
                    continue
                h.update(rel.encode("utf-8") + b"\0")
                with open(path, "rb") as f:
                    h.update(f.read())
                h.update(b"\0")
    return h.hexdigest()


def pkgmeta(folders, changelog, requires=()):
    # The packager copies the project directory into .release/<package-as>
    # and moves every addon folder up to the top level of the zip;
    # package-as must name one of them (the one whose TOC it reads).
    first = folders[0]
    lines = ["package-as: %s" % first, "enable-nolib-creation: no"]
    if changelog:
        lines += ["manual-changelog: CHANGELOG.md"]
    if requires:
        # CurseForge project relations (by slug), set on upload.
        lines += ["", "required-dependencies:"] + ["  - %s" % s for s in requires]
    lines += ["", "move-folders:"]
    lines += ["  %s/%s: %s" % (first, f, f) for f in folders]
    lines += ["", "ignore:", "  - CHANGELOG.md",
              # Debug-only: the TOC's #@debug@ block that loads it is stripped too.
              "  - WowDict/InGameTests.lua"]
    return "\n".join(lines) + "\n"


FONT = "WowDict/Fonts/WowDict.ttf"


def check_font(d):
    """Release gate for a staged main project: the bundled font must ship and
    cover every character of the addon's own text and glossary, or labels
    in those characters render blank (the font is generated, see
    tools/build_font.py). Returns a list of problems."""
    path = os.path.join(d, FONT)
    if not os.path.isfile(path):
        return ["%s is missing: run tools/build_font.py" % FONT]
    from fontTools.ttLib import TTFont
    cmap = TTFont(path).getBestCmap()
    problems = []
    for folder in ("WowDict", "WowDict_Glossary"):
        base = os.path.join(d, folder)
        if not os.path.isdir(base):
            continue
        for name in sorted(os.listdir(base)):
            if not name.endswith(".lua"):
                continue
            with open(os.path.join(base, name), encoding="utf-8") as f:
                text = f.read()
            missing = sorted({c for c in text if 0x20 <= ord(c) <= 0xFFFF and ord(c) not in cmap})
            if missing:
                problems.append("%s/%s: %d characters not in %s: %s"
                                % (folder, name, len(missing), FONT, ascii("".join(missing[:40]))))
    return problems


def commit(d, version, origin):
    # The packager only ships files git tracks, and our packs and font are
    # generated: give each project a throwaway repository with everything
    # committed and tagged with the release version.
    def git(*a):
        subprocess.run(["git", "-C", d] + list(a), check=True, stdout=subprocess.DEVNULL)
    git("init", "-q")
    git("config", "core.autocrlf", "false")
    if origin:
        git("remote", "add", "origin", origin)
    git("add", "-A")
    git("-c", "user.name=WowDict release", "-c", "user.email=release@localhost",
        "commit", "-q", "-m", "WowDict %s" % version)
    git("tag", version)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(ROOT, ".stage"))
    ap.add_argument("--move", action="store_true", help="move pack folders instead of copying (CI)")
    ap.add_argument("--version", help="commit each project in its own git repository tagged with this version")
    ap.add_argument("--changelog", help="markdown file shipped as every project's changelog")
    ap.add_argument("--origin", help="origin URL recorded in the throwaway repositories")
    args = ap.parse_args()
    with open(os.path.join(ROOT, "release", "projects.json"), encoding="utf-8") as f:
        projects = json.load(f)["projects"]
    packs = sorted(d for d in os.listdir(ROOT)
                   if d.startswith("WowDict_") and os.path.isfile(os.path.join(ROOT, d, d + ".toc")))
    plan = assign(projects, packs)
    main_slug = next(p["slug"] for p in projects if p["targets"] is None)
    if os.path.exists(args.out):
        # git marks its object files read-only, which Windows refuses to delete.
        shutil.rmtree(args.out, onerror=lambda fn, p, _: (os.chmod(p, stat.S_IWRITE), fn(p)))
    for p in projects:
        folders = plan[p["slug"]]
        if not folders:
            print("%s: no packs, skipped" % p["slug"], file=sys.stderr)
            continue
        d = os.path.join(args.out, p["slug"])
        os.makedirs(d)
        for folder in folders:
            src, dst = os.path.join(ROOT, folder), os.path.join(d, folder)
            if args.move and folder != "WowDict":
                shutil.move(src, dst)
            else:
                shutil.copytree(src, dst)
        shutil.copy(os.path.join(ROOT, "LICENSE"), d)
        if args.changelog:
            shutil.copy(args.changelog, os.path.join(d, "CHANGELOG.md"))
        requires = [] if p["targets"] is None else [main_slug]
        with open(os.path.join(d, ".pkgmeta"), "w", encoding="utf-8", newline="\n") as f:
            f.write(pkgmeta(folders, args.changelog, requires))
        if p["targets"] is None:
            problems = check_font(d)
            if problems:
                sys.exit("release gate failed:\n  " + "\n  ".join(problems))
        if args.version:
            commit(d, args.version, args.origin)
            if p["targets"] is None:
                tracked = subprocess.run(["git", "-C", d, "ls-files", "--error-unmatch", FONT],
                                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                if tracked.returncode != 0:
                    sys.exit("release gate failed: %s is not committed, the packager would drop it" % FONT)
        print("%s: %d folders" % (p["slug"], len(folders)), file=sys.stderr)
        print("\t".join([p["slug"], d, p["curse"], content_hash(d, folders, requires)]))


if __name__ == "__main__":
    main()
