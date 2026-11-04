# Tempo presets for the F7 toggle (D-041). Run: python3 tools/tempo_presets.py
# Spawn grows by k = 1.5 / rat_start_interval (all roles scaled by k); XP thresholds from level 3 on are
# multiplied by k so the path keeps its times (Fireball / key 3 at ~1:50); level 2 threshold is set
# so level 2 arrives at its own target. Assumes all enemies killed and collected (as --collect-all).
XP = [10, 25, 50, 85, 140, 240, 340, 450]          # total XP for levels 2..9 (prototype.md §2)
PRESETS = [("now", 1.5, 15, 80, 20), ("fast", 1.0, 10, 140, 15), ("very fast", 0.7, 7, 200, 10)]
for name, rat, slot1, magnet, l2 in PRESETS:
    k = 1.5 / rat
    l2_xp = XP[0] if name == "now" else round(l2 / rat)   # rats only before 1:00, 1 XP each
    rest = [round(x * k) for x in XP[1:]]
    print(f"{name:9s}: spawn x{k:.2f} (rats every {rat}s -> {0.5/k:.2f}s at 6:00, other roles every {4/k:.1f}s),"
          f" slot 1 recharge {slot1}s ({60/slot1:.0f} casts/min), magnet {magnet}px,"
          f" XP thresholds L2 {l2_xp}, L3+ {rest}")
print("cap: 150 enemies alive (conventions §8) — at x2.14 the bot must report if the cap is hit")
