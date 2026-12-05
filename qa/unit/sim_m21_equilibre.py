import math, random, sys
FUT=(35.4,43.7); CH=(44.6,43.7); ROWZ=45.4
SLOTX=[40-4.4+2.2*i for i in range(5)]; SLOTZ=50.1
def run(P, skill, seed):
    rnd=random.Random(seed)
    slots=[None]*5; arrived=0; g=b=0; left=110.0; t=0; dt=0.05
    pl=[40.0,46.3]; carry=False; pstate='idle'; react=0
    br=dict(x=CH[0],z=ROWZ,st='idle',tgt=-1,t=0,cup=False)
    def tgt_br():
        for i in range(4,-1,-1):
            if slots[i] is not None: return i
        return -1
    def arrival(id):
        left_=sum(1 for i in range(5) if slots[i] is not None and i<2)
        right_=sum(1 for i in range(5) if slots[i] is not None and i>2)
        lf= left_<right_ or (left_==right_ and id%2==0)
        order=[1,0,3,4] if lf else [3,4,1,0]
        order.insert(2,2)
        for i in order:
            if slots[i] is None: return i
        return -1
    def walk(o,x,z,sp):
        d=math.hypot(x-o[0],z-o[1])
        if d<=0.05: return True
        s=min(sp*dt,d); o[0]+=(x-o[0])/d*s; o[1]+=(z-o[1])/d*s
        return d-s<=0.05
    bpos=[br['x'],br['z']]
    while left>0:
        left-=dt; t+=dt
        for i in range(5):
            if slots[i] is not None:
                slots[i]-=dt
                if slots[i]<=0: slots[i]=None
        due=int((110-left)/P['every'])
        if arrived<P['arr'] and arrived<=due:
            i=arrival(arrived)
            if i>=0: slots[i]=P['pat']; arrived+=1
        # breton
        s=br['st']
        if s=='idle':
            tg=tgt_br()
            if tg>=0: br['tgt']=tg; br['st']='fetch'
        elif s=='fetch':
            if walk(bpos,CH[0],ROWZ,P['bsp']): br['st']='fill'; br['t']=P['fill']
        elif s=='fill':
            br['t']-=dt
            if br['t']<=0: br['cup']=True; br['st']='bring'
        elif s=='bring':
            t2=br['tgt']
            if t2<0 or slots[t2] is None: t2=tgt_br(); br['tgt']=t2
            if t2<0: br['st']='return'
            elif walk(bpos,SLOTX[t2],ROWZ,P['bsp']): br['st']='give'; br['t']=P['pause']
        elif s=='give':
            br['t']-=dt
            if br['t']<=0:
                t3=br['tgt']
                if t3>=0 and slots[t3] is not None: slots[t3]=None; b+=1
                br['cup']=False; br['st']='idle'
        elif s=='return':
            if walk(bpos,CH[0],ROWZ,P['bsp']): br['st']='idle'
        # joueur
        if react>0: react-=dt; continue
        if not carry:
            sp=skill['run']
            if math.hypot(pl[0]-FUT[0],pl[1]-FUT[1])<1.9:
                carry=True; react=skill['react']
            else: walk(pl,FUT[0],FUT[1]+0.0,sp*1.0)
        else:
            sp=skill['run']*0.7
            # nearest client
            best=None;bd=1e9
            for i in range(5):
                if slots[i] is not None:
                    d=math.hypot(pl[0]-SLOTX[i],pl[1]-SLOTZ)
                    if d<bd: bd=d;best=i
            if best is None: walk(pl,40,47,sp); continue
            if bd<2.9: slots[best]=None; g+=1; carry=False; react=skill['react']
            else: walk(pl,SLOTX[best],47.3,sp)
    return g,b
cur=dict(every=2.6,arr=38,pat=12,bsp=4.6,fill=0.8,pause=0.6)
def evalp(P,name):
    for sk,label in [(dict(run=7.5,react=0.15),'bon'),(dict(run=5.5,react=0.5),'moyen'),(dict(run=4.2,react=0.7),'marche')]:
        w=0;gold=0;sil=0;n=200;G=0;B=0
        for s in range(n):
            g,b=run(P,sk,s); G+=g;B+=b
            if g>b: w+=1
            if g>=14 and g-b>=6: gold+=1
            elif g>=11 and g>b: sil+=1
        print(f"{name:8s}{label:7s} win {w/n:4.0%} gold {gold/n:4.0%} silver+ {sil/n:4.0%} moy {G/n:.1f}-{B/n:.1f}")
if __name__=="__main__":
    evalp(cur,'actuel')
