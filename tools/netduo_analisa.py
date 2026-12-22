# Lê os CSV da bancada tools/NetDuo.tscn: por trecho (tambor, volta, descida, ultimate), viradas
# do sprite, piscadas de 1 quadro e tamanho do passo. Uso: python3 tools/netduo_analisa.py <csv>...
import csv, sys, math, statistics as st
def load(p):
    rows=list(csv.DictReader(open(p)))
    out={'blue':[], 'red':[]}
    for r in rows: out[r['team']].append(r)
    return out
def seg_stats(rs, label):
    if len(rs)<3: return
    flips=[int(r['flip']) for r in rs]
    blips=sum(1 for i in range(1,len(rs)-1) if flips[i]!=flips[i-1] and flips[i]!=flips[i+1])
    changes=sum(1 for i in range(1,len(rs)) if flips[i]!=flips[i-1])
    xs=[float(r['px']) for r in rs]; ys=[float(r['py']) for r in rs]
    steps=[math.hypot(xs[i]-xs[i-1], ys[i]-ys[i-1]) for i in range(1,len(rs))]
    dxs=[xs[i]-xs[i-1] for i in range(1,len(rs))]
    moving=[s for s in steps if s>0.05]
    med=st.median(moving) if moving else 0
    # x back-steps: dx sign opposite to overall direction
    tot=xs[-1]-xs[0]; sgn=1 if tot>=0 else -1
    back=sum(1 for d in dxs if d*sgn < -0.3)
    stalls=sum(1 for i in range(1,len(steps)-1) if steps[i]<0.05 and steps[i-1]>0.3 and steps[i+1]>0.3)
    big=sum(1 for s in steps if med>0 and s>med*2.5)
    anims=sorted(set(r['anim'] for r in rs))
    print(f"  {label:<22} quadros={len(rs):4d} viradas={changes:3d} pisca1q={blips:3d} passo_med={med:5.2f} recuos_x={back:3d} paradas={stalls:3d} saltos={big:3d}  anims={anims[:4]}")
def segments(rs):
    # split by (deployed, skill, returning, intro) runs
    segs=[]; cur=[]; key=None
    for r in rs:
        k=(r['deployed'], r['skill']!='', r['returning'], r['intro'])
        if k!=key and cur: segs.append((key,cur)); cur=[]
        key=k; cur.append(r)
    if cur: segs.append((key,cur))
    return segs
for p in sys.argv[1:]:
    d=load(p); print(p.split('/')[-1])
    for team in ['red','blue']:
        print(' time', team)
        for key,rs in segments(d[team]):
            dep,skill,ret,intro=key
            if len(rs)<5: continue
            if dep=='0':
                # board hero: only print if it moved
                xs=[float(r['px']) for r in rs]; ys=[float(r['py']) for r in rs]
                if max(xs)-min(xs)<1 and max(ys)-min(ys)<1: continue
                label='tabuleiro'
            else:
                label=('skill' if skill else 'ult')+('_volta' if ret=='1' else '')+('_'+intro if intro else '')
            seg_stats(rs, f"{label} t={float(rs[0]['t']):.1f}")
