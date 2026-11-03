# Starting-number calculations for docs/prototype.md (run: python3 tools/prototype_numbers.py)
def avg(n, s, flat=0): return n*(s+1)/2 + flat
def clamp(x, lo=0.05, hi=0.95): return max(lo, min(hi, x))
CRIT = 1/20  # natural 20, dice x2
def auto(n, s, cd, flat=0, crit=True, hits=1):
    a = avg(n, s, flat) * hits
    e = a + (CRIT*avg(n, s)*hits if crit else 0)
    return a, e, e/cd
def save_dmg(dmg, dc, bonus):
    ps = clamp((21-(dc-bonus))/20)
    return ps, (1-ps)*dmg + ps*dmg/2
print("== hero (Wizard, D&D rules) ==")
for lvl, prof, intmod, hp in [(1,2,3,8),(3,2,3,8+2*6),(5,3,4,8+4*6),(9,4,4,8+8*6)]:
    print(f"L{lvl}: prof +{prof}, INT +{intmod}, spell DC {8+prof+intmod}, HP {hp}")
print("== auto spells (always hit, crit 5%) ==")
for name,args in [("Fire Bolt 1d10 cd1.0",(1,10,1.0)),("Fire Bolt L5 2d10 cd1.0",(2,10,1.0)),
                  ("Ray of Frost 1d8 cd1.5",(1,8,1.5)),("Shocking Grasp 1d8 cd2.0 aura",(1,8,2.0)),
                  ("Scorching Ray 3x2d6 cd4.0",(2,6,4.0,0,True,3))]:
    a,e,d = auto(*args); print(f"{name}: avg {a:.1f}, exp {e:.2f}, DPS {d:.2f}")
a,e,d = auto(1,4,3.0,1,False,3); print(f"Magic Missile 3x(1d4+1) cd3.0 no crit: {a:.1f}, DPS {d:.2f}")
print("== manual spells: cast-roll multipliers ==")
up = (10*1.0 + 9*1.1 + 1*2.0)/20; both = (1*0.5 + 18*1.0 + 1*2.0)/20
print(f"mode 'only up' (1-10 x1, 11-19 x1.1, 20 x2): mean x{up:.3f}")
print(f"mode 'both ways' (1 x0.5, 2-19 x1, 20 x2): mean x{both:.3f}")
ps, e = save_dmg(avg(2,8), 13, 1); print(f"Thunderwave 2d8={avg(2,8)} DC13 vs CON+1: save {ps:.0%}, exp {e:.2f}/enemy; up {e*up:.2f}, both {e*both:.2f}")
ps, e = save_dmg(avg(8,6), 15, 1); print(f"Fireball 8d6={avg(8,6)} DC15 vs DEX+1: save {ps:.0%}, exp {e:.2f}/enemy; up {e*up:.2f}, both {e*both:.2f}")
print("== single-target build DPS at L9 (FB2d10 + ScRay + MM + RoF) ==")
dps = auto(2,10,1.0)[2] + auto(2,6,4.0,0,True,3)[2] + auto(1,4,3.0,1,False,3)[2] + auto(1,8,1.5)[2]
print(f"sustained {dps:.1f} DPS; boss vulnerable 40 s -> HP ~{dps*40:.0f}")
print("== hits to kill (SRD-like HP) with Fire Bolt 1d10 (5.5) ==")
for n,hp in [("rat",5),("goblin",7),("wolf",11),("skeleton",13),("zombie",15),("ogre elite",59)]:
    print(f"{n} HP {hp}: {hp/5.5:.1f} hits L1, {hp/11:.1f} hits L5")
