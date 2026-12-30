import sys; from PIL import Image
o=sys.argv[1]; c=int(sys.argv[2]); fs=sys.argv[3:]; w=1600//c; h=int(w*720/1280); W=Image.new('RGB',(w*c,h*((len(fs)+c-1)//c)))
for i,f in enumerate(fs): W.paste(Image.open(f).convert('RGB').resize((w,h),Image.LANCZOS),((i%c)*w,(i//c)*h))
W.save(o)
