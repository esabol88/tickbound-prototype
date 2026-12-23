#!/usr/bin/env python3
"""Write the identity registry and the proposed reference manifest from sprint2/notes.json and the measurements.
Usage (repository root): python3 art-direction/tools/docs.py"""
import csv, json, os
from characters import CHARACTERS

A = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
ROOT = os.path.dirname(A)
IDS = {r["path"]: r["id"] for r in csv.DictReader(open(os.path.join(A, "inventory", "assets.csv")))}
N = json.load(open(os.path.join(A, "sprint2", "notes.json")))
BLOCK = {"wenna": "D4", "halvar": "D5", "brand": "D7", "hrefna": "D6", "beorn": "D6", "garmund": "D2", "osric": "D3",
         "captain": "D14", "freawyn": "D15"}

DP = os.path.join(A, "validation", "data", "decisions.v1.json")
DEC = json.load(open(DP)) if os.path.exists(DP) else {}

def aid(p):
    return IDS.get(p, "no id")

def main():
    os.makedirs(os.path.join(A, "registry"), exist_ok=True)
    os.makedirs(os.path.join(A, "references"), exist_ok=True)
    reg, md, entries = {}, [], []
    major = []
    for key, name, ident, reps in CHARACTERS:
        c = N["characters"].get(key)
        if not c:
            raise SystemExit("no notes for " + key)
        allreps = [dict(asset_id=aid(r[1][0]), path=r[1][0], kind=r[0], used_by=r[2]) for r in reps]
        cands = {k: dict(asset_id=aid(p), path=p) for k, p in c["candidates"].items()}
        for p in cands.values():
            assert os.path.exists(os.path.join(ROOT, p["path"])), p
        is_major = any(x.startswith("MAJOR") for x in c["conflicts"])
        if is_major:
            major.append(name)
        said = DEC.get("identity_directions", {}).get(key)
        reg[key] = dict(approved_direction=said, canonical=DEC.get("canon", {}).get(key), name=name, game_identity=ident, identity=c["identity"], conflicts=c["conflicts"],
                        open_decision=BLOCK.get(key), representations=allreps)
        entries.append(dict(subject=key, name=name, status=c["candidate_status"], depends_on=BLOCK.get(key),
                            candidates=cands))
        i = c["identity"]
        md += ["## %s%s" % (name, "  (MAJOR CONFLICT)" if is_major else ""), "",
               "`%s` · board: `../sprint2/boards/characters/%s.jpg`%s" % (ident, key, " · decision %s" % BLOCK[key] if key in BLOCK else ""), "",
               *(["**Approved direction (no file approved):** " + said, ""] if said else []),
               "| trait | description |", "|---|---|"]
        md += ["| %s | %s |" % (k.replace("_", " "), v) for k, v in i.items()]
        md += ["", "Conflicts: " + ("none seen" if not c["conflicts"] else "")]
        md += ["- " + x for x in c["conflicts"]]
        md += ["", "Proposed (not approved): " + (", ".join("%s `%s` %s" % (k, v["asset_id"], v["path"]) for k, v in cands.items()) or "nothing until the decision is made"), ""]
    head = ["# Character identity registry", "",
            "Descriptions are visual judgements from the current art. Ages are apparent ages, not story facts.",
            "Where pictures disagree the conflict is listed. Approved directions (Sprint 3) are marked; no file is approved.", "",
            "Characters with a major conflict (%d): %s." % (len(major), ", ".join(major)), ""]
    open(os.path.join(A, "registry", "CHARACTERS.md"), "w").write("\n".join(head + md))
    json.dump(reg, open(os.path.join(A, "registry", "characters.json"), "w"), indent=1, ensure_ascii=False)

    def ref(subject, path, note, depends=None):
        return dict(subject=subject, status="proposed", asset_id=aid(path), path=path, note=note, depends_on=depends)
    manifest = dict(
        schema="scyld-reference-manifest/1", code_commit="71ef99a",
        status_values={"approved": "explicitly stated by the creative director", "proposed": "suggested by the auditor, not approved",
                       "blocked": "cannot be proposed until a decision is made"},
        approved=[
            dict(id="A1", statement="Painted PS1-era character portraits establish the identity of named characters.", names_no_file=True),
            dict(id="A2", statement="The original red-caped captain is the primary reference for world sprite proportions, pixel density, outlines and construction.",
                 names_no_file=True, note="The design is approved; which file holds it is proposal C1 (decision D14)."),
            dict(id="A3", statement="Standard world grid is 32x32 px.", names_no_file=True),
            dict(id="A4", statement="Crimson defenders and near-black green attackers.", names_no_file=True,
                 note="Current art does not match (decision D8)."),
        ],
        approved_directions=[dict(id=k, statement=v, names_no_file=True, approved_on=DEC.get("approved_on"))
                             for k, v in sorted(DEC.get("statements", {}).items(), key=lambda i: int(i[0][1:]))],
        approved_files=DEC.get("approved_files", []),
        proposed_general=[
            ref("C1 captain master sprite", "art/upper/Actor/captain32.png", "29 px tall, four directions", "D14"),
            ref("C2 named-character sprite", "art/people32/garmund.png", "matches captain construction", "D9"),
            ref("C3 keep resident sprite", "art/keep5/people/hanna/sheet.png", "non-soldier body in the same system", "D9"),
            ref("C4 painted portrait", "art/siege/heroes/Garmund.png", "soft painted rendering", "D1"),
            ref("C5 compact tactical portrait", "art/keep5/people/cuth/portrait.png", "closest match to its painting", "D1"),
            ref("C6 immediate environment", "art/painted/Scenes/keep_hall/base_sound.png", "exact 4 px grid", "D11"),
            ref("C7 tile furnishings", "art/env32/Furnishings.png", "1:1 with the captain", "D11"),
            ref("C8 distant background", "art/siege3/sky/watch_sky_01.png", "distance only", "D11"),
            ref("C9 interface", "art/keep8ui/frames/panel_navy.png", "navy and gold frame language", "D12"),
        ],
        characters=entries)
    missing = []
    for e in manifest["proposed_general"]:
        if e["asset_id"] == "no id":
            missing.append(e["path"])
    json.dump(manifest, open(os.path.join(A, "references", "manifest.json"), "w"), indent=1, ensure_ascii=False)
    print("characters", len(reg), "major", len(major), "missing", missing)

if __name__ == "__main__":
    main()
