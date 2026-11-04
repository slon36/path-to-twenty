# Synergy numbers for the "Книга Мага" concept (SRD 5.2.1 rules). Run: python3 tools/synergy_values.py
def p_save(dc, b): return max(.05, min(.95, (21 - (dc - b)) / 20))
def half_mult(p): return (1 - p) + p / 2            # expected damage share with "save for half"
DC = 15                                            # spell DC at levels 5-9 (prototype.md §3)
ENEMIES = {"rat": 0, "wolf": 2, "goblin": 2, "zombie": -2}   # DEX save bonus (SRD stat blocks)

print("1) Web (Restrained: DEX saves with Disadvantage) -> Fireball / Lightning Bolt, DC 15")
for e, b in ENEMIES.items():
    p = p_save(DC, b); pd = p * p; ps = p_save(DC, b - 2); psd = ps * ps
    print(f"   {e:6s} save {p:.0%} -> {pd:.0%} (web) -> {psd:.0%} (web+Slow -2): damage x{half_mult(p):.2f} -> "
          f"{half_mult(pd):.2f} -> {half_mult(psd):.2f} ({half_mult(psd)/half_mult(p)-1:+.0%})")
print("   + webs burn: 2d4 = 5 fire to everyone in the web; + Restrained = speed 0 (they stop reaching you)")

print("2) Hold Person (Humanoid only: goblins) / Hold Monster (any creature: ogre; circle 5 = wizard level 9)")
print("   Paralyzed: hits within 5 ft are Critical Hits -> Shocking Grasp aura on the held target")
sg = 2 * 4.5                                       # Shocking Grasp 2d8 at levels 5+ (cantrip scaling)
for hp, name in ((200, "ogre"), (950, "boss")):
    base, crit = sg / 1.2, 2 * sg / 1.2            # aura every 1.2 s; crit doubles dice (SRD)
    print(f"   {name}: aura {base:.1f}/s -> {crit:.1f}/s (x2), time {hp/base:.0f}s -> {hp/crit:.0f}s on aura alone")
print("   Find Familiar delivers touch spells (SRD): the familiar next to the held ogre = second crit aura")

print("3) Zombie Undead Fortitude: at 0 HP, CON save DC 5+damage (CON +3) -> 1 HP, unless Radiant or crit")
for d in (5, 8, 11, 15, 20):
    p = max(.05, min(.95, (21 - (5 + d - 3)) / 20))
    print(f"   lethal hit of {d:2d}: zombie stays at 1 HP {p:.0%}")
print("   crits never trigger it: Fate (casts crit 16-20), natural 20, Paralyzed auto-crit, Sacred Flame (radiant)")

print("4) Wolves Pack Tactics: Advantage if an ally is within 5 ft and NOT Incapacitated")
p_hit, p_adv = 0.65, 1 - 0.35 ** 2                  # +4 vs AC 12
print(f"   wolf hit chance {p_hit:.0%} -> pack {p_adv:.0%} (+{p_adv/p_hit-1:.0%} damage); "
      "Sleep / Hypnotic Pattern make allies Incapacitated -> pack bonus gone")

print("5) Zombie immunities (SRD): Exhaustion -> Sleep auto-fails; Poison/Poisoned -> Ray of Sickness, Stinking Cloud useless")
print("6) Haste: speed x2, +2 AC, extra action; when it ends — Incapacitated, speed 0 for a turn (SRD)")
print("   trade-off by rule: plan the end of Haste away from the crowd")
