# listen <iface> <secs>: prints discovery packets heard (IPv4 + IPv6 multicast, broadcast) | send <iface> <name>
import socket,struct,sys,time,select
m,ifc,x=sys.argv[1:4]; i=socket.if_nametoindex(ifc)
if m=='listen':
    a=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); a.setsockopt(1,2,1); a.bind(('',5353)); a.setsockopt(0,35,struct.pack('4s4si',socket.inet_aton('224.0.0.251'),b'\0'*4,i))
    b=socket.socket(socket.AF_INET6,socket.SOCK_DGRAM); b.setsockopt(41,26,1); b.setsockopt(1,2,1); b.bind(('',5353))
    for g in('ff02::fb','ff05::2'): b.setsockopt(41,20,socket.inet_pton(10,g)+struct.pack('I',i))
    c=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); c.setsockopt(1,6,1); c.bind(('',6767)); got=set(); end=time.time()+float(x)
    while time.time()<end:
        for s in select.select([a,b,c],[],[],.2)[0]: got.add(s.recvfrom(2000)[0].decode())
    print(' '.join(sorted(got)) or 'NOTHING')
else:
    for _ in range(3):
        s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.setsockopt(0,32,struct.pack('4s4si',b'\0'*4,b'\0'*4,i)); s.sendto((x+':mDNS4').encode(),('224.0.0.251',5353))
        s=socket.socket(socket.AF_INET6,socket.SOCK_DGRAM); s.setsockopt(41,17,i); s.setsockopt(41,18,4); s.sendto((x+':mDNS6').encode(),('ff02::fb',5353)); s.sendto((x+':matter-group6').encode(),('ff05::2',5353))
        s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.setsockopt(1,6,1); s.sendto((x+':broadcast').encode(),('10.0.20.255',6767)); time.sleep(.3)
