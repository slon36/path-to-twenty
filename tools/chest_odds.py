# Ogre chest odds and budget (D-038 proposal). Run: python3 tools/chest_odds.py
# Compares with Vampire Survivors chest config (wiki: first Silver Bat, Mad Forest 9:00:
# 5 items 3%, 3 items 10%, 1 item 50%, fallback 1 item; each roll independent).
from fractions import Fraction as F

def vs_expected(p5=0.03, p3=0.10):
    # rolls in order 5 -> 3 -> 1 (1-item roll or fallback both give 1)
    e5 = p5; e3 = (1 - p5) * p3; e1 = 1 - e5 - e3
    return {"1": e1, "3": e3, "5": e5, "E": e1 + 3 * e3 + 5 * e5}

def d20_bands(lo3, adv=False):
    # 1..lo3-1 -> 1 upgrade, lo3..19 -> 3, 20 -> 5
    def p_le(k):  # P(result <= k)
        q = F(k, 20)
        return q * q if adv else q
    p1 = p_le(lo3 - 1); p5 = 1 - p_le(19); p3 = 1 - p1 - p5
    return {"1": float(p1), "3": float(p3), "5": float(p5), "E": float(p1 + 3 * p3 + 5 * p5)}

LEVEL_PICKS = 8      # prototype: choices on levels 2..9 (prototype.md §2), subclass not counted
CARD_VALUE = 1 / 0.85 - 1  # cooldown -15% card = +17.6% to one spell (D-034, card_values.py)

print("VS early boss chest:", {k: round(v, 3) for k, v in vs_expected().items()})
for lo3 in (12, 13, 14, 15, 16):
    n = d20_bands(lo3); a = d20_bands(lo3, adv=True)
    print(f"3 upgrades from {lo3:2d}: normal 1/3/5 = {n['1']:.2f}/{n['3']:.2f}/{n['5']:.2f} E={n['E']:.2f}"
          f" (+{n['E']/LEVEL_PICKS:.0%} to run picks) | advantage E={a['E']:.2f}"
          f" 1/3/5 = {a['1']:.2f}/{a['3']:.2f}/{a['5']:.2f}")
print(f"natural 20 -> 5 upgrades = +{5/LEVEL_PICKS:.0%} of run picks at once")

# Invulnerability after the choice screen (VS: brief invulnerability after level up)
REACTION = 0.25    # s, typical visual reaction time (start value)
SPEED = 240.0      # px/s hero speed (prototype.md §3, T-012)
ESCAPE = 60.0      # px to step out of an adjacent rat ring (start value, check by eye)
print(f"i-frames needed = reaction {REACTION}s + escape {ESCAPE/SPEED:.2f}s = {REACTION + ESCAPE/SPEED:.2f}s"
      f" (contact interval 1.0 s, enemy.gd)")
