import math,urllib.request,concurrent.futures as cf
n=2**12; tx=lambda l:int((l+180)/360*n); ty=lambda l:int((1-math.asinh(math.tan(math.radians(l)))/math.pi)/2*n)
def g(t): open('dem/%d_%d.png'%t,'wb').write(urllib.request.urlopen('https://s3.amazonaws.com/elevation-tiles-prod/terrarium/12/%d/%d.png'%t,timeout=30).read())
L=[(x,y) for x in range(tx(6.47),tx(6.75)+1) for y in range(ty(36.45),ty(36.19)+1)]
with cf.ThreadPoolExecutor(6) as e: list(e.map(g,L))
print(len(L))
