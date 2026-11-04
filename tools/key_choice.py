# Parity of manual spell choices on one key (D-040). Run: python3 tools/key_choice.py
# Value = area covered (enemy circles touching the shape, mean radius 13 px) x average damage.
# Uniform crowd density is the reference; the bot table in the PR is the second check.
import math
R = 13                                   # mean enemy radius, px (enemy.gd)
def circle(r): return math.pi * (r + R) ** 2
def cone(length, deg): return deg / 360 * math.pi * (length + R) ** 2
def line(length, width): return length * (width + 2 * R)
TW = circle(120) * 9.0                   # Thunderwave 2d8, r120 (key 1 reference)
FB = circle(150) * 28.0                  # Fireball 8d6, r150 (key 3 reference)
print("key 1 vs Thunderwave (2d8, r120, knockback):")
for L, a, note in ((112, 53, "SRD 15 ft cone, T-018"), (112, 90, ""), (225, 90, "proposal: 30 ft, 90 deg")):
    print(f"   Burning Hands 3d6 cone {L}px {a}deg: {cone(L, a) * 10.5 / TW:.2f} {note}")
print("key 3 vs Fireball (8d6, r150):")
for w, note in ((38, "SRD 5 ft, T-018"), (76, "proposal: 10 ft")):
    print(f"   Lightning Bolt 8d6 line 750x{w}: {line(750, w) * 28 / FB:.2f} {note}")
print("target band 0.85-1.15 (no empty choice); Burning Hands trades knockback for range and fire,")
print("Lightning Bolt trades area for reach (750 px vs r150)")
