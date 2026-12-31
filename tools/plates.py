# number plates: white in front, yellow behind, "serial category+year wilaya" like in Algeria (invented numbers)
from PIL import Image,ImageDraw,ImageFont
F=ImageFont.truetype('/usr/share/fonts/truetype/crosextra/Carlito-Bold.ttf',92)
for k,(n) in enumerate(['00001 126 01','21300 124 16','41635 123 16','30618 125 31','25740 119 25','47052 121 47','23916 122 23','77777 126 16']):
    for y in (0,1):
        im=Image.new('RGB',(512,116),(246,190,34) if y else (244,244,240)); d=ImageDraw.Draw(im); d.rounded_rectangle([3,3,508,112],10,outline=(22,22,24),width=5); w=d.textlength(n,font=F); t=Image.new('L',(int(w)+4,116),0); ImageDraw.Draw(t).text((2,2),n,font=F,fill=255); t=t.resize((452,116)); im.paste((18,18,20),(30,0),t); im.save(f'/home/user/dz-drive-game/tex/plate{k}{"y" if y else ""}.png',optimize=True)
