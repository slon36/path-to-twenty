# Card value comparison (D-034). Run: python3 tools/card_values.py
# Level 5 reference build (after T-012 numbers): Fire Bolt 2d10 @1.0s, Scorching Ray 3x2d6 @4s,
# Shocking Grasp 2d8 @1.2s on ~2 enemies, Thunderwave 2d8 on ~4 enemies every ~7.5s (2 slots / 15s),
# Fireball 8d6 on ~6 enemies every 25s. Saves: enemy +1 vs DC 15 (L5).
def avg(n,s): return n*(s+1)/2
def save_mult(dc,b=1):
    p=max(.05,min(.95,(21-(dc-b))/20)); return (1-p)+p/2
UP=lambda crit_faces: ( (10*1.0 + (9-(crit_faces-1))*1.1)/20 , crit_faces/20 )  # base mult part, crit chance
def manual_mult(crit_faces=1, reroll_low=0, adv=False):
    # 'only up': 1-10 x1, 11..(20-crit) x1.1, crit faces: dice x2 (approx whole damage x2)
    import itertools
    def face_val(f):
        if f>=21-crit_faces: return 2.0
        return 1.1 if f>=11 else 1.0
    tot=0
    for f in range(1,21):
        if adv:
            v=sum(max(face_val(f),face_val(g)) for g in range(1,21))/20
        else:
            v=face_val(f)
            if f<=reroll_low: v=sum(face_val(g) for g in range(1,21))/20
        tot+=v
    return tot/20
def build(ruin=0, int_bonus=0, crit_faces=1, reroll_low=0, dc=15, fb_dice=2):
    m=manual_mult(crit_faces,reroll_low)
    fire_bolt=(avg(fb_dice,10)*1.05+ruin+int_bonus)/1.0
    ray=3*(avg(2,6)*1.05+ruin+int_bonus)/4 + 3*3/4
    shock=2*(avg(2,8)*1.05+ruin+int_bonus)/1.2
    tw=4*(avg(2,8)+int_bonus)*save_mult(dc)*m/7.5
    fb=6*(avg(8,6)+ruin+int_bonus)*save_mult(dc)*m/25
    return dict(fire_bolt=fire_bolt,ray=ray,shock=shock,thunder=tw,fireball=fb,total=fire_bolt+ray+shock+tw+fb)
base=build()
print("L5 build total DPS (no subclass):", round(base['total'],1))
print("Ruin +2:", round(build(ruin=2)['total'],1))
for name,kw in [("Fate A: casts crit 19-20 + reroll 1-5",dict(crit_faces=2,reroll_low=5)),
                ("Fate B: casts crit 18-20",dict(crit_faces=3)),
                ("Fate C: casts crit 17-20",dict(crit_faces=4)),
                ("Fate D: casts crit 18-20 AND autos crit 18-20",None)]:
    if kw: print(name, round(build(**kw)['total'],1), " manual mult", round(manual_mult(kw['crit_faces'],kw.get('reroll_low',0)),3))
# Fate D: autos crit 15% instead of 5% -> autos dice part *(1+0.15) vs (1+0.05)
b=build(crit_faces=3)
autos_dice = avg(2,10)/1.0 + 3*avg(2,6)/4 + 2*avg(2,8)/1.2
print("Fate D:", round(b['total'] + autos_dice*0.10,1))
print("\nnat20-moments per minute on casts (Thunderwave 8/min, Fireball 2.4/min):")
for cf,label in [(1,"base 5%"),(2,"19-20"),(3,"18-20")]:
    print(f"  {label}: {round(10.4*cf/20,2)} crits/min")
print("advantage on a cast: crit chance 9.75%, manual mult", round(manual_mult(1,0,True),3))
print("\nCard values at L5 (DPS gain):")
print(" +1 die Fire Bolt (2d10->3d10):", round(build(fb_dice=3)['total']-base['total'],1))
print(" cooldown -15% Fire Bolt:", round(base['fire_bolt']*(1/0.85-1),1))
print(" INT +1 (+1 dmg all hits, DC+1):", round(build(int_bonus=1,dc=16)['total']-base['total'],1))
print(" INT +1 damage-only:", round(build(int_bonus=1)['total']-base['total'],1))
print(" INT DC+1 only:", round(build(dc=16)['total']-base['total'],1))
print(" L1 check: +1 die Fire Bolt 1d10->2d10 = +", round(avg(1,10)*1.05,1),"DPS = +100%")
