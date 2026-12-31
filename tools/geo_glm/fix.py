# last step: the slip road beside the ramp north-west of Guelma runs 7 m further out, so that it does not touch the rising carriageway
import struct,zlib,numpy as np
F='/home/user/dz-drive-game/guelma/roads.bin'; b=open(F,'rb').read(); n=struct.unpack('<9i',b[4:40]); raw=bytearray(zlib.decompress(b[40:])); o=np.cumsum([0]+list(n))
p=np.frombuffer(raw,'<f4',n[5]//4,o[5]).reshape(-1,2).copy(); k=0
for x,z,X,Z in [(-1360,-1566,-1362.5,-1566.5),(-1371,-1529,-1378,-1530.5),(-1375,-1514,-1383,-1515.5),(-1380,-1500,-1389,-1502),(-1388,-1487,-1395,-1489),(-1400,-1474,-1403,-1476)]:
    i=np.where((np.hypot(p[:,0]-x,p[:,1]-z)<1.2))[0]
    for q in i:
        if any(np.hypot(p[j,0]+1410,p[j,1]+1465)<2 or np.hypot(p[j,0]+1435,p[j,1]+1456)<2 for j in range(q,min(q+10,len(p)))): p[q]=(X,Z); k+=1
print('moved',k); raw[o[5]:o[6]]=p.tobytes()
if k==6: open(F,'wb').write(b[:40]+zlib.compress(bytes(raw),9))
