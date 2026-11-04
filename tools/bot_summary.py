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
# T-017: "BOT hp lost total X after chest Y" (Y — a number or "none") -> means over the seeds.
hp_total, hp_after = [], []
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
        r"^BOT (?!level|start|end|dm roll|damage |item wand bolt |item regain |hp lost ).*$", text, re.M)]
    hits = [int(k) for k in re.findall(r"^BOT item wand bolt hits (\d+)", text, re.M)]
    regained = sum(int(k) for k in re.findall(r"^BOT item regain \S+ \+(\d+)", text, re.M))
    if hits or regained:
        mean_hits = statistics.mean(hits) if hits else 0
        items.append(f"seed {s}: wand bolts {len(hits)}, hits {sum(hits)} (mean {mean_hits:.1f}), "
                     f"charges regained {regained}")
    for total, after in re.findall(r"^BOT hp lost total (\d+) after chest (\d+|none)", text, re.M):
        hp_total.append(float(total))
        if after != "none": hp_after.append(float(after))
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
if hp_total:
    after = f"{statistics.mean(hp_after):.1f} ({len(hp_after)} seeds with a chest)" if hp_after else "none"
    print(f"-- hp lost (mean over {len(hp_total)} seeds) --")
    print(f"total {statistics.mean(hp_total):.1f} | after chest {after}")
print("-- events --"); print("\n".join(other) or "(none)")
print("-- ends --"); print("\n".join(ends) or "(none)")
print(f"ERROR/WARNING lines in bot logs: {errors}")
