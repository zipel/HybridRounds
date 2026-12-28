"""Dump chosen FIT messages. Never prints positions or serial numbers.
usage: python3 -I tools/fit/fitdump.py <file.fit> <message numbers>, such as 18,207,225,312 (session, app id, sets, splits)."""
import struct, sys, datetime
BASE = {0:("B",0xFF),1:("b",0x7F),2:("B",0xFF),3:("h",0x7FFF),4:("H",0xFFFF),5:("i",0x7FFFFFFF),6:("I",0xFFFFFFFF),
 8:("f",None),9:("d",None),10:("B",0),11:("H",0),12:("I",0),13:("B",0xFF),14:("q",0x7FFFFFFFFFFFFFFF),15:("Q",0xFFFFFFFFFFFFFFFF),16:("Q",0)}
PRIVATE={(0,3),(23,3),(20,0),(20,1),(18,3),(18,4),(18,29),(18,30),(18,31),(18,32),(18,38),(18,39),(19,3),(19,4),(19,5),(19,6),(19,27),(19,28),(19,29),(19,30),(160,1),(160,2),(3,1),(3,2),(3,3),(3,4)}
def dec(raw,base,big):
    n=base&0x1F
    if n==7: return raw.split(b"\0")[0].decode("utf-8","replace") or None
    f,inv=BASE.get(n,("B",0xFF)); s=struct.calcsize(f); out=[]
    for i in range(0,len(raw)-s+1,s):
        v=struct.unpack((">" if big else "<")+f,raw[i:i+s])[0]
        out.append(None if (f in "fd" and v!=v) or v==inv else v)
    if not out or all(v is None for v in out): return None
    return out[0] if len(out)==1 else out
def messages(path):
    d=open(path,"rb").read(); pos=d[0]; end=pos+struct.unpack_from("<I",d,4)[0]; defs={}
    while pos<end:
        h=d[pos]; pos+=1
        if h&0x80: loc,isdef=(h>>5)&3,False
        else: loc,isdef=h&15,bool(h&0x40)
        if isdef:
            big=d[pos+1]==1; num=struct.unpack_from(">H" if big else "<H",d,pos+2)[0]; c=d[pos+4]; pos+=5
            fs=[tuple(d[pos+3*i:pos+3*i+3]) for i in range(c)]; pos+=3*c; dv=[]
            if h&0x20:
                k=d[pos]; pos+=1; dv=[tuple(d[pos+3*i:pos+3*i+3]) for i in range(k)]; pos+=3*k
            defs[loc]=(num,big,fs,dv); continue
        num,big,fs,dv=defs[loc]; vals={}
        for f,s,b in fs:
            raw=d[pos:pos+s]; pos+=s
            vals[f]=("<hidden>" if (num,f) in PRIVATE and dec(raw,b,big) is not None else dec(raw,b,big))
        devs=[]
        for f,s,i in dv: devs.append((i,f,d[pos:pos+s])); pos+=s
        yield num,vals,devs
def when(t): return datetime.datetime.fromtimestamp(t+631065600).strftime("%Y-%m-%d %H:%M:%S")
if __name__=="__main__":
    path=sys.argv[1]; want={int(x) for x in sys.argv[2].split(",")}
    for num,vals,devs in messages(path):
        if num in want:
            v={k:x for k,x in vals.items() if x is not None}
            for k in (253,2,4):
                if k in v and isinstance(v[k],int) and v[k]>900000000: v[k]=when(v[k])
            print(num,v,[(i,f,r.hex()) for i,f,r in devs] if devs else "")
