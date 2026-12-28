"""Copy of an edited HIIT file with Hybrid Rounds' values as version 1.0.0 saves them, under a store entry's app id.
usage: to_store_app.py <in> <out> <strength first 0/1> <app id>. The app id is the one in the app's address in the store
(apps.garmin.com/apps/<id>), not the manifest's (2026-12-28). The file needs total (id 14) and runs (1-4) in metres, as
set_distance.py writes them. Drops the test values and Runs 5-8, adds the pace of Runs 1-4 from each round's own time."""
import sys,struct,uuid
src,dst,first,app=sys.argv[1:5]; app=uuid.UUID(app).bytes
d=open(src,'rb').read(); hdr=d[0]; end=hdr+struct.unpack_from('<I',d,4)[0]; assert d[8:12]==b'.FIT' and len(d)==end+2
T=[0x0000,0xCC01,0xD801,0x1400,0xF001,0x3C00,0x2800,0xE401,0xA001,0x6C00,0x7800,0xB401,0x5000,0x9C01,0x8801,0x4400]
def crc(b):
    c=0
    for x in b:
        t=T[c&15]; c=(c>>4)&0xFFF; c=c^t^T[x&15]; t=T[c&15]; c=(c>>4)&0xFFF; c=c^t^T[(x>>4)&15]
    return c
assert crc(d[:end])==struct.unpack_from('<H',d,end)[0]
def walk():
    pos=hdr; defs={}
    while pos<end:
        start=pos; h=d[pos]; pos+=1
        if h&0x80: loc,isdef=(h>>5)&3,False
        else: loc,isdef=h&15,bool(h&0x40)
        if isdef:
            e='>' if d[pos+1]==1 else '<'; num=struct.unpack_from(e+'H',d,pos+2)[0]; n=d[pos+4]; pos+=5
            fs=[tuple(d[pos+3*i:pos+3*i+3]) for i in range(n)]; pos+=3*n; std=pos; dv=[]
            if h&0x20: k=d[pos]; pos+=1; dv=[tuple(d[pos+3*i:pos+3*i+3]) for i in range(k)]; pos+=3*k
            defs[loc]=(num,e,fs,dv,d[start:pos]); yield 'def',num,e,loc,d[start:pos],{},{},std-start; continue
        num,e,fs,dv,_=defs[loc]; at={}; dat={}
        for f,s,b in fs: at[f]=d[pos:pos+s]; pos+=s
        std=pos
        for f,s,i in dv: dat[f]=d[pos:pos+s]; pos+=s
        yield 'data',num,e,loc,d[start:pos],at,dat,std-start
msgs=list(walk())
# Each round's own time (active sets, ms), then the runs among them.
rounds=[struct.unpack(e+'I',a[0])[0] for k,n,e,l,r,a,v,s in msgs if k=='data' and n==225 and a[5][0]==1]
times=[t for i,t in enumerate(rounds) if (i%2==1)==(first=='1')][:4]
def pace(metres,ms): # as paceText in HybridRoundsView.mc
    if metres in (0,65535) or metres<50 or ms<=0: return ''
    secs=int(ms/metres+0.5); return f'{secs//60}:{secs%60:02d}' if secs<600 else str((secs+30)//60)
KEEP=[14,1,2,3,4]; out=bytearray(); defs={}; last206=max(i for i,m in enumerate(msgs) if m[0]=='data' and m[1]==206 and m[5][1][0] in KEEP)
for i,(k,n,e,loc,raw,a,v,std) in enumerate(msgs):
    if k=='def':
        defs[loc]=raw
        if n==18:
            dv=[(14,2,0)]+[(r,2,0) for r in (1,2,3,4)]+[(r,5,0) for r in (15,16,17,18)]
            raw=bytes([raw[0]|0x20])+raw[1:std]+bytes([len(dv)])+b''.join(bytes(x) for x in dv)
    elif n==207:
        assert raw.count(a[1])==1 and len(a[1])==16; raw=raw.replace(a[1],app)
    elif n==206:
        if a[1][0] not in KEEP: continue
        if a[1][0]==14: assert raw.count(a[2])==1; raw=raw.replace(a[2],b'\x84') # two bytes now
    elif n==18:
        total=struct.unpack(e+('I' if len(v[14])==4 else 'H'),v[14])[0]; runs=[struct.unpack(e+'H',v[r])[0] for r in (1,2,3,4)]
        paces=[pace(m,t) for m,t in zip(runs,times+[0]*4)]
        raw=raw[:std]+struct.pack(e+'5H',total,*runs)+b''.join(p.encode().ljust(5,b'\0') for p in paces)
        print('total',total,'runs',runs,'pace',paces)
    out+=raw
    if i==last206: # the pace fields, then the message's own definition again
        for r in range(4):
            name=f'pace_{r+1}'.encode()+b'\0'; unit=b'min/km\0'
            out+=bytes([0x40|loc,0,0])+struct.pack('<H',206)+bytes([6,0,1,2,1,1,2,2,1,2,3,len(name),7,8,len(unit),7,14,2,0x84])
            out+=bytes([loc,0,15+r,7])+name+unit+struct.pack('<H',18)
        out+=defs[loc]
new=bytearray(d[:hdr])+out; struct.pack_into('<I',new,4,len(out))
if hdr==14: struct.pack_into('<H',new,12,crc(new[:12]))
new+=struct.pack('<H',crc(new)); open(dst,'wb').write(new)
