# XP thresholds for docs/prototype.md §2 (run: python3 tools/xp.py)
# Cumulative XP by time, assuming the player kills ~80% of what spawns (starting assumption).
KILL=0.8
xp_role={'rat':1,'wolf':2,'archer':2,'zombie':3}
start={'rat':0,'wolf':60,'archer':120,'zombie':150}
def rat_rate(t): return 1/(1.5 - t/360)            # rats per second, interval 1.5 -> 0.5 over 360 s
def other_rate(t, s): return 1/4 if t>=s else 0     # 1 every 4 s
targets=[(2,20),(3,45),(4,75),(5,110),(6,150),(7,195),(8,240),(9,285)]
dt=0.01; t=0; xp=0; out={}; marks=[s for _,s in targets]
while t<=300:
    xp += KILL*dt*(rat_rate(t)*1 + sum(other_rate(t,start[r])*xp_role[r] for r in ('wolf','archer','zombie')))
    for lvl,s in targets:
        if abs(t-s)<dt/2: out[lvl]=xp
    t+=dt
prev=0
print("lvl time cumXP  step(XP to next)")
for lvl,s in targets:
    c=round(out[lvl]); print(f"L{lvl} {s//60}:{s%60:02d} {c:5d} {c-prev:5d}"); prev=c
