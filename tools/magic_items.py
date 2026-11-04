# Magic items for the prototype (D-039 proposal v2): value vs card budget with OVERKILL.
# Run: python3 tools/magic_items.py
# Rules: SRD 5.2.1 (Wand of Lightning Bolts, Staff of Power), translated; L5 build from card_values.py.
# v2 after the independent review: effective damage = min(damage, enemy HP) on the enemy mix,
# no cast d20 / no Fate refund on item use, Staff of Power passive per SRD (+2 AC, not +2 DC).
from functools import lru_cache

def dice(n, s):                          # distribution {total: probability}
    dist = {0: 1.0}
    for _ in range(n):
        new = {}
        for t, p in dist.items():
            for f in range(1, s + 1): new[t + f] = new.get(t + f, 0) + p / s
        dist = new
    return dist

def p_save(dc, bonus): return max(.05, min(.95, (21 - (dc - bonus)) / 20))

# Enemy mix at ~4:30 (prototype.md §6): rats 1 per 0.75 s, wolves/archers/zombies 1 per 4 s each
# HP grows 20%/min (data/enemies.csv) -> x1.9 at 4:30; save bonus from enemies.csv;
# attack bonus from SRD stat blocks (Giant Rat +4, Wolf +4, Goblin Minion +4, Zombie +3); radius enemy.gd
G = 1 + 0.2 * 4.5
MIX = {"rat": (1 / 0.75, round(7 * G), 4, 0, 12), "wolf": (0.25, round(11 * G), 4, 1, 14),
       "archer": (0.25, round(7 * G), 4, 1, 12), "zombie": (0.25, round(15 * G), 3, 3, 16)}
       # (spawn rate, HP, attack bonus, save bonus, radius px)
W = sum(v[0] for v in MIX.values())

def effective(dist, dc=None, add=0):
    """Expected min(damage, HP) over the mix; save for half if dc given."""
    total = 0
    for rate, hp, _, sv, _r in MIX.values():
        e = 0
        for d, p in dist.items():
            full = min(d + add, hp)
            if dc is None: e += p * full
            else:
                ps = p_save(dc, sv); e += p * ((1 - ps) * full + ps * min((d + add) // 2, hp))
        total += rate / W * e
    return total

mean_hp = sum(v[0] / W * v[1] for v in MIX.values())
# L5 build effective DPS (card_values.py shapes): Fire Bolt 2d10/1s, Scorching Ray 3x2d6/4s,
# Shocking Grasp 2d8 on 2 enemies /1.2s, Thunderwave 2d8 on 4 /7.5s (CON DC15), Fireball 8d6 on 6 /25s
CAST = 1.10
build = {"fire_bolt": effective(dice(2, 10)) / 1.0,
         "scorching": 3 * effective(dice(2, 6)) / 4,
         "shock": 2 * effective(dice(2, 8)) / 1.2,
         "thunder": 4 * effective(dice(2, 8), dc=15) * CAST / 7.5,
         "fireball": 6 * effective(dice(8, 6), dc=15) * CAST / 25}
B = sum(build.values())
card_fb = effective(dice(2, 12)) - build["fire_bolt"]          # bigger die d10->d12 on Fire Bolt
card_cd = build["fire_bolt"] * (1 / 0.85 - 1)                  # cooldown -15% Fire Bolt
CARD = (card_fb + card_cd) / 2
# Anchor v2: upgrade cards are tiny once Fire Bolt overkills rats, so the ogre item is budgeted as
# the biggest normal pick — learning a new auto spell (mean of the 4 others, effective DPS).
NEW_SPELL = (build["scorching"] + build["shock"] + 3 * effective(dice(1, 4), add=1) / 2.0
             + effective(dice(1, 8)) / 1.5) / 4
WINDOW, DAWNS = 170, 3
BUDGET = NEW_SPELL * WINDOW
print(f"mean enemy HP {mean_hp:.1f}; L5 build effective DPS {B:.1f} (raw model 45.5 -> overkill cut)")
print(f"upgrade card (effective) {CARD:.2f} DPS; new auto spell {NEW_SPELL:.2f} DPS"
      f" -> item budget = new spell x {WINDOW}s = {BUDGET:.0f} (band 0.7-1.3)")

# Wand of Lightning Bolts: 7 charges + 1d6+1 per dawn; 8d6 line 750x38 px through the NEAREST enemy
PX = 7.5; dens = 6 / (3.14159 * 150 ** 2)
r_mean = sum(v[0] / W * v[4] for v in MIX.values())
dens = 6 / (3.14159 * (150 + r_mean) ** 2)     # v3: Fireball's 6 also counts touching circles
hits = dens * (100 * PX) * (5 * PX + 2 * r_mean) + 1   # circles touching the line; +1 aimed nearest
charges = 7 + DAWNS * 3.5                      # v3: dawn 1d6 (SRD 1d6+1 = 1.08; 1d6 keeps the wand rarer)
wand = charges * hits * effective(dice(8, 6), dc=15)
print(f"wand: {charges:.1f} charges x {hits:.1f} hits x {effective(dice(8,6),dc=15):.1f} eff = {wand:.0f}"
      f" = {wand/BUDGET:.2f} budget; kills {charges*hits:.0f}")
for regain, label in ((4.5, "1d6+1 (SRD)"), (3.5, "1d6"), (2.5, "1d4")):
    c = 7 + DAWNS * regain; v = c * hits * effective(dice(8, 6), dc=15)
    print(f"   dawn {label}: {v/BUDGET:.2f} budget")

# Staff of Power: 20 charges. Held (SRD): +2 AC, +2 saves, +2 spell attacks.
# Our enemies always hit -> translate +2 AC to damage taken x p(hit AC14)/p(hit AC12).
def p_hit(ac, b): return max(.05, min(.95, (21 - (ac - b)) / 20))
red = sum(v[0] / W * (1 - p_hit(14, v[2]) / p_hit(12, v[2])) for v in MIX.values())
brk_hits = dens * 3.14159 * (30 * PX) ** 2
brk = brk_hits * min(80 * 0.95 + 160 * 0.05, 999)   # 80 kills everything but ogre/boss
eff_brk = brk_hits * mean_hp
print(f"staff of power: damage taken -{red:.0%} while held; break kills {brk_hits:.1f} enemies at once"
      f" ({eff_brk:.0f} eff dmg = {eff_brk/BUDGET:.2f} budget) + boss 80/160; self 10 HP on 1-10")
print(f"   hero AC 12 assumed (wizard 10 + DEX 2); "
      "offense alone is low on purpose: role = survival + one panic button (bot: HP lost after chest)")

# v3 Staff of Power: no Magic Missile (it duplicates the auto spell); passive + hold-to-break only.
brk_full = brk_hits * sum(v[0] / W * min(v[1], 80 * (1 - p_save(17, v[3])) + 40 * p_save(17, v[3]))
                          for v in MIX.values())
print(f"staff of power v3: break with 20 charges {brk_full:.0f} eff ({brk_full/BUDGET:.2f} budget), "
      f"damage taken -{red:.0%} while held -> value is defense, measured by bot (HP lost, time alive)")
print(f"wand vs Fireball rhythm: {charges:.1f} bolts vs {WINDOW/25:.1f} Fireballs in {WINDOW}s")

# v3 chest: identification d20 + INT (+4 at levels 5-9, prototype.md §3) vs DC 10 (our translation;
# SRD has the DC scale, not the rule). Success 6-19 (70%): choose 1 of 2 at full charges;
# fail 1-5 (25%): choose, but half charges; natural 20 (5%): both + golden world. Wanted item 100%.
print("chest: success 70%, fail 25% (half charges), nat 20 5% (both); wanted item 100%")
