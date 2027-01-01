"""python tools/estela_expressions.py <face_sheet.png> <out.jpg>: the expressions sheet (art above) over the same moods in game (below).
Render the sheet with tools/face_sheet.gd at -28. Centred between the eyes; the scales differ a little."""
import sys
from PIL import Image
art=Image.open('review/estela/art/estela-expressions.png').convert('RGB')
f=Image.open(sys.argv[1]).convert('RGB')
n=480
# rest, apologetic, embarrassed, hopeful / delighted, startled, sad, laughing
cells=[0,2,3,4,5,6,7,8]
# midpoint between the eyes per drawing
mid=[(215,247),(715,263),(1232,267),(1735,234),(217,779),(725,798),(1216,820),(1735,785)]
ART=420; 
out=Image.new('RGB',(n*4,n*4))
for i in range(8):
    x,y=mid[i]; w=ART; l,t=x-int(w*.42),y-int(w*.46)
    a=Image.new('RGB',(w,w),(243,234,222)); a.paste(art.crop((max(l,0),max(t,0),l+w,min(t+w,1152))),(max(-l,0),max(-t,0)))
    k=cells[i]; m=f.crop((k%4*n,k//4*n,k%4*n+n,k//4*n+n))
    c,r=i%4,i//4
    out.paste(a.resize((n,n),Image.LANCZOS),(c*n,r*2*n)); out.paste(m,(c*n,(r*2+1)*n))
out.save(sys.argv[2],quality=92)
