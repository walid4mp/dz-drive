# wardrobe textures from the CC0 MakeHuman set: resized; grey ones are tinted in the game
from PIL import Image; import numpy as np, sys
A='/tmp/claude-0/s/467002195843/scratchpad/dl/a2/web/assets/textures/'; T='/home/user/dz-drive-game/human/'
def tex(src,dst,size,grey=None,gain=1.,soft=1.):
    i=Image.open(A+src); a=i.convert('RGBA').getchannel('A') if src.endswith('webp') else None; r=np.asarray(i.convert('RGB')).astype(float)*gain
    if grey: l=r@[.3,.59,.11]; q=l[np.asarray(a)>128].mean() if a else np.median(l); l=q+(l-q)*(soft if soft!=1 or not dst.startswith('hair') else .7); m=l[np.asarray(a)>128].mean() if a else np.median(l); l=np.clip(l*(grey*255/m),0,255); r=np.repeat(l[:,:,None],3,2)
    o=Image.fromarray(np.clip(r,0,255).astype(np.uint8)); 
    if a: o.putalpha(a)
    o=o.resize((size,size),Image.LANCZOS); o.save(T+dst+('.png' if a else '.jpg'),**({} if a else {'quality':88}))
W=[('male_casualsuit03.jpg','shirt',512,.72),('male_casualsuit01.jpg','denimj',512,.70),('male_elegantsuit01.jpg','suit_m',1024,None,1.25),('female_elegantsuit01.jpg','suit_f',512,None),('donitz_monk_robe.jpg','robe',512,.72),('mindfront_kimono.jpg','caftan',512,.78),('female_sportsuit01.jpg','sport',512,.70),('toigo_dress_with_tiered_skirt.jpg','kabyle',512,.86),('toigo_halter_dress_midi.jpg','even',512,.70),('toigo_camisole_dress_with_full_skirt.jpg','summer',512,None),('male_worksuit01.jpg','overall',512,None),('ours_space_suit.jpg','race',1024,None),('matcreator_mc-skinsuit_2022.jpg','biker',512,.62),('toigo_wool_pants.jpg','trousers',512,.72),('cortu_cargo_pants.webp','cargo',512,.72),('toigo_harem_pants.jpg','sarouel',512,.82),
 ('shoes06.jpg','sh_run',512,None),('shoes01.jpg','sh_brown',512,None),('shoes03.jpg','sh_boot',512,None),('shoes04.jpg','sh_black',512,None),('toigo_ankle_boots_male.jpg','sh_ankm',256,None),('toigo_ankle_boots_female.jpg','sh_ankf',256,None),('toigo_mj_cloth_shoes.jpg','sh_flat',256,None),('fedora01.jpg','fedora',256,.72),('aethelraed_unraed_cloche_hat.jpg','bucket',256,.72),
 ('short02.webp','hair_md',512,.62),('short03.webp','hair_me',512,.62),('short04.webp','hair_mg',512,.62),('afro01.webp','hair_afro',512,.5),('cortu_short_messy_hair.webp','hair_messy',512,.62),('culturalibre_hair_05.webp','hair_curlm',512,.62),('bob01.webp','hair_fd',512,.62),('bob02.webp','hair_fe',512,.62),('braid01.webp','hair_fg',512,.62,1.,.25),('cortu_straight_bangs.webp','hair_bang',512,.62),('toigo_curled_under_bob.webp','hair_curlf',512,.62),('beard_goatee.webp','goatee',256,.5),('beard_short.webp','beard',512,.5),('rehmanpolanski_beard_viking.webp','fullbeard',256,.5),('rehmanpolanski_moustache_viking.webp','moust',256,.5),
 ('spamrakuen_sagerfrogs_glasses_01.webp','gl_way',256,None),('spamrakuen_sagerfrogs_glasses_02.webp','gl_slim',256,None),('spamrakuen_tbm_glasses_frames_01.webp','gl_clear',256,None),('toigo_round_glasses_leopard.webp','gl_round',256,None),('culturalibre_hero_mask_3.webp','domino',256,.7),('culturalibre_hero_mask_4.webp','catmask',256,None)]
for w in W: tex(*w)
rng=np.random.default_rng(3)
def save(n,a,**k): Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(T+n,**k)
# woven wool, tiles: threads both ways with a little irregularity
y,x=np.mgrid[0:256,0:256]; th=np.where((x//4+y//4)%2,np.sin(np.pi*(x%4+.5)/4),np.sin(np.pi*(y%4+.5)/4)); ir=rng.normal(0,1,(64,1)).repeat(4,0)*5+rng.normal(0,1,(1,64)).repeat(4,1)*5+rng.normal(0,5,(256,256)); g=165+45*th+ir; save('wool.jpg',np.repeat(g[:,:,None],3,2),quality=88)
# band masks: white stripe pair; gold embroidery; Kabyle zigzags
def rgba(n,h): return np.zeros((h,n,4))
s=rgba(256,32); u=(np.arange(256)+.5)/256-.5
for c in(-.115,.0,.115): s[:,abs(u-c)<.032]=[245,245,245,255]
s[:,:,:3]=245; save('stripe.png',s)
G=rgba(128,128); yy,xx=np.mgrid[0:128,0:128]; d=abs(xx-63.5); G[:,:,:3]=[214,160,60]; G[:,:,3]=0
z=(yy%32-15.5); m=((d<26)&(d>23))|((d<21)&(d>18))|((np.hypot((xx-63.5)*.9,z)<13)&(np.hypot((xx-63.5)*.9,z)>9))|(np.hypot(xx-63.5,z)<4)|((abs(d-13.5)<2.5)&(abs(abs(z)-13)<3)); G[m]=[255,205,105,255]; G[(d<27)&~m]=[150,96,24,255]; save('gold.png',G)
K=rgba(256,256); tr=lambda f,a:abs(((xx2*f/256)%1)-.5)*2*a
yy2,xx2=np.mgrid[0:256,0:256]; bandc=[(200,20,25),(250,190,20),(20,60,150),(20,120,60),(200,20,25)]
q=yy2-8; K[(q>=0)&(q<88)]=[170,16,20,255]
for i,c in enumerate([(250,190,20),(20,60,150),(245,240,230),(250,190,20)]):
    zz=q-14-i*17-tr(4,12); K[(abs(zz)<3.4)]=[*c,255]
K[((q>=0)&(q<5))|((q>=83)&(q<88))]=[250,190,20,255]; K[:,:,:3][K[:,:,3]==0]=[170,16,20]; save('kab.png',K)
for s_ in 'mf': i=np.asarray(Image.open(T+f'jeans_{s_}.jpg').convert('RGB')).astype(float)@[.3,.59,.11]; md=np.median(i); save(f'jeans_{s_}g.jpg',np.repeat((190+(i-md)*.8)[:,:,None],3,2),quality=88)
for s,g in(('m','male'),('f','female')):
    for k,a in(('a','middleage_caucasian'),('o','old_caucasian'),('k','young_african'),('q','old_african')): tex(f'skin_{a}_{g}.jpg',f'skin_{s}{k}',1024)

M=rgba(128,128); M[:,:]=[238,240,243,255]; yy3,xx3=np.mgrid[0:128,0:128]; M[(yy3<13)|(xx3<13)|(yy3>120)]=[238,240,243,0]
for l in(40,58,76): M[l:l+2,13:]=[205,210,218,255]
save('facemask.png',M)
