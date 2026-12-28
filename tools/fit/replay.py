"""Works a class out again from the steps in every record (developer field 13), the way source/Stride.mc does with nothing
learned yet, and compares with what the field saved.
usage: python3 -I tools/fit/replay.py <file.fit> <typical cadence> <speed setting, km/h> <walking step, m> <run>...
Each run as from-to, in seconds since the start: 822-1488. Typical cadence and walking step depend on the user's height
(Stride.mc): don't write them down, this repo is public."""
import sys,struct,os,importlib.util
sp=importlib.util.spec_from_file_location('fitdump',os.path.join(os.path.dirname(os.path.abspath(__file__)),'fitdump.py')); fd=importlib.util.module_from_spec(sp); sp.loader.exec_module(fd)
def slen(c,own,kmh):
    u=kmh*1000/60/own; return max(0.6*u,min(1.4*u,u*(1+2.0*(c/own-1))))
typ,kmh,walk=map(float,sys.argv[2:5]); windows=[tuple(map(int,w.split('-'))) for w in sys.argv[5:]]
rows=[]; ses={}
for num,v,d in fd.messages(sys.argv[1]):
    if num==20:
        for i,f,r in d:
            if f==13: rows.append((v[253],struct.unpack('<H',r)[0]))
    if num==18:
        for i,f,r in d:
            if len(r)==2: ses[f]=struct.unpack('<H',r)[0]
t0=rows[0][0]; print(len(rows),'records, steps',rows[0][1],'to',rows[-1][1],'| seconds without new steps while running:',sum(1 for a,b in zip(rows,rows[1:]) if b[1]==a[1] and any(x<=b[0]-t0<y for x,y in windows)))
ow=[0,0]; ring=[]; last=None; out=[]
D={i:0.0 for i in range(len(windows))}
for t,c in rows:
    new=0 if last is None else c-last; last=c; ring=(ring+[c])[-11:]; s=len(ring)-1; cad=(ring[-1]-ring[0])*60//s if s else 0
    for i,(a,b) in enumerate(windows):
        if a<=t-t0<b:
            if cad<130: D[i]+=new*walk
            else:
                ow[0]+=new; ow[1]+=1; D[i]+=new*slen(cad,(typ*.5+ow[0])/(.5+ow[1]/60),kmh)
print('from the steps:',{i+1:round(x,1) for i,x in D.items()},'| saved by the field:',{i:ses.get(i) for i in (1,2,14)})
