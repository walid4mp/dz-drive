import sys,os; from PIL import Image
# contact sheet; a file that does not exist leaves a red cell, so an old sheet is never mistaken for a new one
o=sys.argv[1]; c=int(sys.argv[2]); fs=sys.argv[3:]; w=1600//c; h=int(w*720/1280); W=Image.new('RGB',(w*c,h*((len(fs)+c-1)//c)),(120,0,0))
for i,f in enumerate(fs):
    if os.path.exists(f): W.paste(Image.open(f).convert('RGB').resize((w,h),Image.LANCZOS),((i%c)*w,(i//c)*h))
    else: print('missing',f)
W.save(o)
