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

# ---- D-041 (after the owner's play: Thunderwave and Burning Hands replaced) ----
DENS = 6 / circle(150)                   # enemies per px^2 (Fireball r150 hits 6, card_values model)
def hits(area): return DENS * area
def save_avg(full, half, p=0.30): return (1 - p) * full + p * half   # DEX save of a rat at DC 15
print("\nD-041 key 1 (circle 1), per cast:")
orb_leap = 1 - 8 * 7 * 6 / 8 ** 3        # SRD: doubles on 3d8 -> the orb leaps once
orb = 13.5 * (1 + orb_leap)
print(f"   Chromatic Orb 3d8, leap on doubles {orb_leap:.1%}: {orb:.1f}")
for r_ft in (5, 7.5, 10):
    extra = hits(circle(r_ft * 7.5)) - 0  # creatures near the target (the target itself counted below)
    knife = 5.5 + (1 + extra) * save_avg(7, 3.5)
    print(f"   Ice Knife 1d10 + 2d6 cold burst {r_ft} ft ({r_ft*7.5:.0f}px): {knife:.1f} = {knife/orb:.2f} of Orb")
print("   Grease: no damage; value = enemies crawl at half speed (bot: HP lost)")
print("D-041 key 3 (circle 3), per cast on uniform crowd:")
n = hits(circle(150))
fb = n * save_avg(28, 14)
lb = hits(line(750, 76)) * save_avg(28, 14)
ice = n * save_avg(25, 12.5)
vit_srd = n * save_avg(25 + 12.5, 12.5)
vit = n * save_avg(20 + 10, 10)
for name, v in (("Fireball 8d6 r150", fb), ("Lightning Bolt 8d6 750x76", lb), ("Ice Storm 2d10+4d6 r150 + slow", ice),
                ("Vitriolic Sphere SRD 10d4+5d4 (circle 4)", vit_srd), ("Vitriolic Sphere ours 8d4+4d4", vit)):
    print(f"   {name}: {v:.0f} = {v/fb:.2f} of Fireball")
