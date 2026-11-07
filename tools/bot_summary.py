"""Summarise bot logs: python3 tools/bot_summary.py LABEL SEED [SEED...]"""
import os, re, sys, statistics
label, seeds = sys.argv[1], sys.argv[2:]
reports = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "reports")
levels, ends, other, errors = {}, [], [], 0
# T-014: "BOT damage <source> <total> (<share>%)", "BOT damage total <sum> dps <x>",
# "BOT damage vs <target> <total>" -> per-seed values, averaged over the seeds that have them.
damage, damage_order = {}, []
# T-016: "BOT item wand bolt hits K at T" and "BOT item regain ..." are many per run -> one line per
# seed under "-- items --" (bolts, mean hits, regained charges); other item / chest lines stay events.
items = []
# T-019: "BOT hp lost total X" (one per run) -> mean; "BOT orb leap at T s" (many) -> count per seed.
hp_lost, leaps = [], []
# T-020: "BOT tempo kills per min X casts per min Y longest quiet Z s" (one per run) -> means;
# "BOT cap hit at T s" (at most one in 10 s) -> count and first time per seed; "BOT start ... tempo=ID".
tempo, caps, modes = {"kills": [], "casts": [], "quiet": []}, [], set()
# T-021: "BOT web restrained N burned|expired at T s" and "BOT hold target ID result R at T s" (many per run)
# -> one line per seed under "-- button 2 --": webs, burned, restrained; holds by result.
button2 = []
# T-022: "BOT fortitude saved|failed|skipped crit dmg D at T s" (many per run) -> lethal hits on zombies,
# how many rose (saved), share and mean damage, per seed and in total ("-- zombie fortitude --").
fortitude, fort_total = [], {"saved": 0, "failed": 0, "skipped crit": 0, "dmg": []}
# T-023: "BOT overkill total X src:N src:N ..." (one per run) -> mean total and by source ("-- overkill --");
# "BOT journal <path of runs.csv>" -> printed once at the end.
overkill, overkill_src, journal_path = [], {}, None
for s in seeds:
    try:
        text = open(os.path.join(reports, f"bot_{label}_seed{s}.log"), encoding="utf-8").read()
    except OSError:
        print(f"seed {s}: no log"); continue
    errors += len(re.findall(r"^(?:ERROR|WARNING)", text, re.M))
    for lvl, t, target in re.findall(r"^BOT level (\d+) at ([\d.]+) s \(target (\d+) s\)", text, re.M):
        levels.setdefault(int(lvl), {"t": [], "target": int(target)})["t"].append(float(t))
    ends += [f"seed {s}: " + l[4:] for l in re.findall(r"^BOT end.*$", text, re.M)]
    other += [f"seed {s}: " + l[4:] for l in re.findall(
        r"^BOT (?!level|start|end|dm roll|damage |item wand bolt |item regain |hp lost |orb leap |tempo kills |cap hit |web restrained |hold target |fortitude |overkill |journal ).*$",
        text, re.M)]
    modes.update(re.findall(r"^BOT start .*tempo=(\w+)", text, re.M))
    for k, c, q in re.findall(r"^BOT tempo kills per min ([\d.]+) casts per min ([\d.]+) longest quiet ([\d.]+) s", text, re.M):
        tempo["kills"].append(float(k)); tempo["casts"].append(float(c)); tempo["quiet"].append(float(q))
    cap_times = [float(t) for t in re.findall(r"^BOT cap hit at ([\d.]+) s", text, re.M)]
    caps.append((s, len(cap_times), cap_times[0] if cap_times else None))
    hits = [int(k) for k in re.findall(r"^BOT item wand bolt hits (\d+)", text, re.M)]
    regained = sum(int(k) for k in re.findall(r"^BOT item regain \S+ \+(\d+)", text, re.M))
    if hits or regained:
        mean_hits = statistics.mean(hits) if hits else 0
        items.append(f"seed {s}: wand bolts {len(hits)}, hits {sum(hits)} (mean {mean_hits:.1f}), "
                     f"charges regained {regained}")
    webs = re.findall(r"^BOT web restrained (\d+) (burned|expired) at", text, re.M)
    holds = re.findall(r"^BOT hold target (\w+) result (\w+) at", text, re.M)
    if webs or holds:
        held = [int(n) for n, _ in webs]
        results = {r: sum(1 for _, x in holds if x == r) for r in ("paralyzed", "saved", "immune")}
        button2.append(f"seed {s}: webs {len(webs)} (burned {sum(1 for _, e in webs if e == 'burned')}), "
                       f"restrained {sum(held)} (mean {statistics.mean(held) if held else 0:.1f}) | holds {len(holds)}: "
                       + ", ".join(f"{r} {n}" for r, n in results.items()))
    fort = re.findall(r"^BOT fortitude (saved|failed|skipped crit) dmg (\d+) at", text, re.M)
    if fort:
        n = {r: sum(1 for x, _ in fort if x == r) for r in ("saved", "failed", "skipped crit")}
        dmg = [int(d) for _, d in fort]
        for r in n: fort_total[r] += n[r]
        fort_total["dmg"] += dmg
        fortitude.append(f"seed {s}: lethal {len(fort)} | rose {n['saved']} ({100 * n['saved'] / len(fort):.0f}%) | "
                         f"failed {n['failed']} | crit (no save) {n['skipped crit']} | mean dmg {statistics.mean(dmg):.1f}")
    for total, rest in re.findall(r"^BOT overkill total (\d+)(.*)$", text, re.M):
        overkill.append(int(total))
        for src, n in re.findall(r"(\w+):(\d+)", rest):
            overkill_src.setdefault(src, []).append(int(n))
    journal_path = (re.findall(r"^BOT journal (.+)$", text, re.M) or [journal_path])[-1]
    hp_lost += [int(x) for x in re.findall(r"^BOT hp lost total (\d+)", text, re.M)]
    leaps.append(len(re.findall(r"^BOT orb leap ", text, re.M)))
    for total, dps in re.findall(r"^BOT damage total (\d+) dps ([\d.]+)", text, re.M):
        damage.setdefault("total", []).append(float(total)); damage.setdefault("dps", []).append(float(dps))
    for target, total in re.findall(r"^BOT damage vs (\w+) (\d+)", text, re.M):
        damage.setdefault("vs " + target, []).append(float(total))
    for source, total in re.findall(r"^BOT damage (?!total |vs )(\w+) (\d+) \(", text, re.M):
        if source not in damage_order: damage_order.append(source)
        damage.setdefault(source, []).append(float(total))
print(f"== bot runs '{label}', seeds {' '.join(seeds)} ==")
print("level | mean time | min-max | target | diff")
for lvl in sorted(levels):
    t = levels[lvl]["t"]; tg = levels[lvl]["target"]; m = statistics.mean(t)
    print(f"{lvl:5} | {m:8.1f}s | {min(t):.0f}-{max(t):.0f}s | {tg:5}s | {m - tg:+.0f}s ({len(t)}/{len(seeds)} seeds)")
if damage:
    total = statistics.mean(damage.get("total", [0])) or 1
    print(f"-- damage by source (mean over {len(damage.get('total', []))} seeds) --")
    for source in damage_order:
        m = statistics.mean(damage[source])
        print(f"{source:15} | {m:9.0f} | {100 * m / total:5.1f}%")
    for key in ["total", "dps"] + sorted(k for k in damage if k.startswith("vs ")):
        if key in damage: print(f"{key:15} | {statistics.mean(damage[key]):9.1f}")
if items: print("-- items --"); print("\n".join(items))
if button2: print("-- button 2 --"); print("\n".join(button2))
if fortitude:
    lethal = len(fort_total["dmg"])
    print("-- zombie fortitude --"); print("\n".join(fortitude))
    print(f"total: lethal {lethal} | rose {fort_total['saved']} ({100 * fort_total['saved'] / lethal:.0f}%) | "
          f"failed {fort_total['failed']} | crit (no save) {fort_total['skipped crit']} | "
          f"rolled saves risen {100 * fort_total['saved'] / max(fort_total['saved'] + fort_total['failed'], 1):.0f}% | "
          f"mean dmg {statistics.mean(fort_total['dmg']):.1f}")
if overkill:
    n = len(overkill)
    print(f"-- overkill (mean over {n} seeds; damage above the health left on killing hits) --")
    print(f"total | {statistics.mean(overkill):.0f} | min-max {min(overkill)}-{max(overkill)}")
    for src in sorted(overkill_src, key=lambda k: -sum(overkill_src[k])):
        print(f"{src:15} | {sum(overkill_src[src]) / n:9.0f}")
if hp_lost: print(f"hp lost (mean over {len(hp_lost)} seeds) | {statistics.mean(hp_lost):.1f} | min-max {min(hp_lost)}-{max(hp_lost)}")
if any(leaps): print(f"orb leaps per seed | {' '.join(map(str, leaps))} | mean {statistics.mean(leaps):.1f}")
if tempo["kills"]:
    print(f"-- tempo {'/'.join(sorted(modes)) or '?'} (mean over {len(tempo['kills'])} seeds) --")
    print(f"kills per min {statistics.mean(tempo['kills']):.1f} | casts per min {statistics.mean(tempo['casts']):.1f}"
          f" | longest quiet {statistics.mean(tempo['quiet']):.1f} s (max {max(tempo['quiet']):.1f})")
    hit = [c for c in caps if c[1]]
    print(f"cap hit (150 alive): {len(hit)}/{len(caps)} seeds"
          + "".join(f" | seed {sd}: {n} lines, first at {t:.0f} s" for sd, n, t in hit))
print("-- events --"); print("\n".join(other) or "(none)")
print("-- ends --"); print("\n".join(ends) or "(none)")
print(f"ERROR/WARNING lines in bot logs: {errors}")
if journal_path: print(f"journal: {journal_path} (and choices.csv next to it)")
