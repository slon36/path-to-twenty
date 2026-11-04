"""Summarise bot logs: python3 tools/bot_summary.py LABEL SEED [SEED...]"""
import re, sys, statistics
label, seeds = sys.argv[1], sys.argv[2:]
levels, ends, other, errors = {}, [], [], 0
for s in seeds:
    try:
        text = open(f"reports/bot_{label}_seed{s}.log", encoding="utf-8").read()
    except OSError:
        print(f"seed {s}: no log"); continue
    errors += len(re.findall(r"^(?:ERROR|WARNING)", text, re.M))
    for lvl, t, target in re.findall(r"^BOT level (\d+) at ([\d.]+) s \(target (\d+) s\)", text, re.M):
        levels.setdefault(int(lvl), {"t": [], "target": int(target)})["t"].append(float(t))
    ends += [f"seed {s}: " + l[4:] for l in re.findall(r"^BOT end.*$", text, re.M)]
    other += [f"seed {s}: " + l[4:] for l in re.findall(r"^BOT (?!level|start|end|dm roll).*$", text, re.M)]
print(f"== bot runs '{label}', seeds {' '.join(seeds)} ==")
print("level | mean time | min-max | target | diff")
for lvl in sorted(levels):
    t = levels[lvl]["t"]; tg = levels[lvl]["target"]; m = statistics.mean(t)
    print(f"{lvl:5} | {m:8.1f}s | {min(t):.0f}-{max(t):.0f}s | {tg:5}s | {m - tg:+.0f}s ({len(t)}/{len(seeds)} seeds)")
print("-- events --"); print("\n".join(other) or "(none)")
print("-- ends --"); print("\n".join(ends) or "(none)")
print(f"ERROR/WARNING lines in bot logs: {errors}")
