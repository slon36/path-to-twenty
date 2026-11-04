# Ruin vs Fate parity by level (D-034). Run: python3 tools/subclass_parity.py
def avg(n,s): return n*(s+1)/2
def sm(dc,b=1):
    p=max(.05,min(.95,(21-(dc-b))/20)); return (1-p)+p/2
def mm(cf): return sum((2.0 if f>=21-cf else (1.1 if f>=11 else 1.0)) for f in range(1,21))/20
def build(lvl, ruin=0, cc=1, refund=False, dm=1.0, recharge=15):
    cd=2 if lvl>=5 else 1; dc=13 if lvl<4 else (14 if lvl<5 else 15)
    fb=(avg(cd,10)*dm*1.05+ruin); ray=(3*(avg(2,6)*dm*1.05+ruin)/4+2.25) if lvl>=3 else 0
    shock=2*(avg(cd,8)*dm*1.05)/1.2   # Ruin +2 does NOT apply to the aura (D-034, fixed after T-013)
    tw_rate=1/(recharge/2); fb_rate=1/25 if lvl>=5 else 0
    if refund:
        p=cc/20; tw_rate/=(1-p); fb_rate/=(1-p)
    return fb+ray+shock+4*avg(2,8)*dm*sm(dc)*mm(cc)*tw_rate+6*(avg(8,6)*dm+ruin)*sm(dc)*mm(cc)*fb_rate
for l,dm in [(3,1.0),(5,1.25),(7,1.5),(9,1.75)]:
    r=build(l,ruin=2,dm=dm); f=build(l,cc=5,refund=True,dm=dm,recharge=12)
    print(f"L{l}: Ruin {r:.1f}  Fate {f:.1f}  ({100*(f/r-1):+.0f}%)")
