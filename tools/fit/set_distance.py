"""Copy of a HIIT file with other run distances, also as Garmin's own distance.
usage: set_distance.py <in> <out> <strength first 0/1> <run 1 m> [<run 2 m> ...]. One distance per run, in metres. Also names the
rounds Treadmill and Total Body: Garmin Connect refused a file with these names and took it without them (2026-12-29). Changes values in place. For a file recorded with a store install before version 0.9.4: doesn't
know the pace values yet."""
import sys,struct
src,dst,first=sys.argv[1:4]; runs=list(map(int,sys.argv[4:])); total=sum(runs)
d=bytearray(open(src,'rb').read()); hdr=d[0]; end=hdr+struct.unpack_from('<I',d,4)[0]; assert d[8:12]==b'.FIT' and len(d)==end+2
T=[0x0000,0xCC01,0xD801,0x1400,0xF001,0x3C00,0x2800,0xE401,0xA001,0x6C00,0x7800,0xB401,0x5000,0x9C01,0x8801,0x4400]
def crc(b):
    c=0
    for x in b:
        t=T[c&15]; c=(c>>4)&0xFFF; c=c^t^T[x&15]; t=T[c&15]; c=(c>>4)&0xFFF; c=c^t^T[(x>>4)&15]
    return c
assert crc(d[:end])==struct.unpack_from('<H',d,end)[0]
pos=hdr; defs={}; M=[]
while pos<end:
    h=d[pos]; pos+=1
    if h&0x80: loc,isdef=(h>>5)&3,False
    else: loc,isdef=h&15,bool(h&0x40)
    if isdef:
        e='>' if d[pos+1]==1 else '<'; num=struct.unpack_from(e+'H',d,pos+2)[0]; n=d[pos+4]; pos+=5
        fs=[tuple(d[pos+3*i:pos+3*i+3]) for i in range(n)]; pos+=3*n; dv=[]
        if h&0x20: k=d[pos]; pos+=1; dv=[tuple(d[pos+3*i:pos+3*i+3]) for i in range(k)]; pos+=3*k
        defs[loc]=(num,e,fs,dv); continue
    num,e,fs,dv=defs[loc]; at={}; dat={}
    for f,s,b in fs: at[f]=(pos,s); pos+=s
    for f,s,i in dv: dat[f]=(pos,s); pos+=s
    M.append((num,e,at,dat))
def u32(e,a): assert a[1]==4; return struct.unpack_from(e+'I',d,a[0])[0]
splits=[(u32(e,a[9]),u32(e,a[78])/1000,e,a) for n,e,a,_ in M if n==312]
mine=[s for i,s in enumerate(splits) if (i%2==1)==(first=='1')]; assert len(mine)==len(runs),len(mine)
def put(e,a,m): assert a[1]==4; struct.pack_into(e+'I',d,a[0],m*100)
for (s,l,e,a),m in zip(mine,runs): put(e,a[3],m)
for n,e,a,v in M:
    if n==20:
        t=u32(e,a[253]); put(e,a[5],round(sum(m*min(1,max(0,(t-s)/l)) for (s,l,_,_),m in zip(mine,runs))))
    if n==18:
        put(e,a[9],total); struct.pack_into(e+('I' if v[14][1]==4 else 'H'),d,v[14][0],total)
        for i,m in enumerate(runs): struct.pack_into(e+'H',d,v[i+1][0],m)
k=0 # exercise names of the rounds: run_indoor/treadmill (52/1), total_body without an exercise (29)
for n,e,a,_ in M:
    if n==225 and d[a[5][0]]==1:
        run=(k%2==1)==(first=='1'); k+=1
        assert a[7][1]==a[8][1]==6 and d[a[7][0]:a[7][0]+6]==b'\xff'*6==d[a[8][0]:a[8][0]+6]
        struct.pack_into(e+'H',d,a[7][0],52 if run else 29)
        if run: struct.pack_into(e+'H',d,a[8][0],1)
struct.pack_into('<H',d,end,crc(d[:end])); open(dst,'wb').write(d)
