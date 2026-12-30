# Speaks Home Assistant's side of the ESPHome protocol to test gale-ha. usage: haclient.py host port [scenario]
import socket,struct,sys,time
H,P=sys.argv[1],int(sys.argv[2]); sc=sys.argv[3] if len(sys.argv)>3 else "list"
def vi(n):
    o=b""
    while n>127: o+=bytes([n&127|128]); n>>=7
    return o+bytes([n])
def msg(t,b=b""): return b"\0"+vi(len(b))+vi(t)+b
def key(k): return b"\x0d"+struct.pack("<I",k)
def fl(n,x): return vi(n*8+5)+struct.pack("<f",x)
def num(n,x): return vi(n*8)+vi(x)
def st(n,x): x=x.encode(); return vi(n*8+2)+vi(len(x))+x
def parse(b):
    i=0; r=[]
    def g():
        nonlocal i; v=s=0
        while True:
            c=b[i]; i+=1; v|=(c&127)<<s; s+=7
            if c<128: return v
    while i<len(b):
        t=g(); f,w=t>>3,t&7
        if w==0: r.append((f,g()))
        elif w==2: l=g(); r.append((f,b[i:i+l].decode("utf-8","replace"))); i+=l
        elif w==5: r.append((f,(struct.unpack("<I",b[i:i+4])[0],round(struct.unpack("<f",b[i:i+4])[0],4)))); i+=4
        else: raise SystemExit("bad wire type %d"%w)
    return r
s=socket.create_connection((H,P),5); buf=b""
def recv(timeout):
    global buf
    end=time.time()+timeout; out=[]
    while True:
        while True:
            try:
                assert not buf or buf[0]==0,buf[:20]
                i=1; v=[]
                for _ in 2*[0]:
                    x=sh=0
                    while True:
                        c=buf[i]; i+=1; x|=(c&127)<<sh; sh+=7
                        if c<128: break
                    v.append(x)
                if len(buf)<i+v[0]: break
                out.append((v[1],parse(buf[i:i+v[0]]))); buf=buf[i+v[0]:]
            except IndexError: break
        left=end-time.time()
        if left<=0: return out
        s.settimeout(left)
        try: d=s.recv(8192)
        except socket.timeout: return out
        if not d: print("closed by unit"); return out
        buf+=d
t=time.time(); s.sendall(msg(1,st(1,"test")+num(2,1)+num(3,10))+msg(3)); print("hello",recv(.7))
s.sendall(msg(9)); print("info",recv(.5))
s.sendall(msg(11)); ents=recv(1.0); names={}
for ty,m in ents:
    d=dict((f,v) for f,v in m if f!=11 or ty!=15)
    if ty!=19: names[d[2][0]]=(d[1],d.get(3))
    if ty==15: print("light effects",[v for f,v in m if f==11])
print(len(names),"entities, end marker",any(t==19 for t,_ in ents)); light=[k for k,v in names.items() if v[0]=="light"][0]; speed=[k for k,v in names.items() if v[0]=="effect_speed"][0]
def show(ms):
    for ty,m in ms:
        d=dict(m); k=d.get(1); n=names.get(k[0]) if isinstance(k,tuple) else None
        print("  ",ty,n[1] if n else "?",{f:(v[1] if isinstance(v,tuple) else v) for f,v in m if f!=1})
s.sendall(msg(20)); show(recv(1.5))
if sc=="light":
    def L(b,w=.4): s.sendall(msg(32,key(light)+b)); show(recv(w))
    print("on red 50%"); L(num(2,1)+num(3,1)+num(4,1)+fl(5,.5)+num(6,1)+fl(7,1)+fl(8,0)+fl(9,0))
    for e in sys.argv[4].split(","): print("effect",e); L(num(2,1)+num(3,1)+num(18,1)+st(19,e),float(sys.argv[5]))
    print("speed 200"); s.sendall(msg(51,key(speed)+fl(2,200))); show(recv(.4))
    print("effect none"); L(num(18,1)+st(19,"None")); print("off"); L(num(2,1)); s.sendall(msg(51,key(speed)+fl(2,100))); recv(.3)
if sc=="update": # presses Install (1) or looks for updates (2), then shows what the unit reports: haclient.py host port update 1 20
    k=[k for k,v in names.items() if v[0]=="system"][0]; print("press",sys.argv[4]); s.sendall(msg(118,key(k)+num(2,int(sys.argv[4])))); show(recv(float(sys.argv[5])))
if sc=="watch": show(recv(float(sys.argv[4])))
s.sendall(msg(7)); print("ping",recv(.3)); s.sendall(msg(5)); print("bye",recv(.5)); print("%.1f s"%(time.time()-t))
