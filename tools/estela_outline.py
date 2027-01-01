"""python tools/estela_outline.py <face_sheet.png at -28> <out.jpg>: the drawn head's outline (red) over the game head (blue), for eight moods.
Both are scaled to the same near-eye width and lined up on the near eye. Each drawing has the game below it."""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import label,binary_fill_holes,binary_erosion,binary_opening,median_filter
art=Image.open('review/estela/art/estela-expressions.png').convert('RGB'); f=Image.open(sys.argv[1]).convert('RGB'); n=480
# near eye centre and width in the drawing, read by eye; laughing uses its closed lid
E=[(282,254,80),(785,266,80),(1290,268,78),(1793,243,80),(281,786,78),(780,798,78),(1279,826,78),(1806,800,78)]
G=[0,2,3,4,5,6,7,8]
def mask(a):
    a=median_filter(a.astype(int),(3,3,1)); bg=np.median(np.r_[a[:12].reshape(-1,3),a[:,:6].reshape(-1,3)],0)
    sat=a.max(2)-a.min(2); m=(np.abs(a-bg).sum(2)>42)
    m=binary_fill_holes(binary_opening(m,iterations=2)); l,k=label(m); return l==np.bincount(l.ravel())[1:].argmax()+1
def near(c):  # the biggest white ball
    a=np.asarray(c).astype(int); w=(a.min(2)>165)&(a.max(2)-a.min(2)<34); w[:, :200]=False; w[:130]=False; w[260:]=False
    w=binary_opening(w,iterations=2); l,k=label(w); i=np.bincount(l.ravel())[1:].argmax()+1; y,x=np.where(binary_fill_holes(l==i)); return (x.min()+x.max())/2,(y.min()+y.max())/2,x.max()-x.min()+1
W=480; S=100  # eye width in the picture
def place(im,e):
    k=S/e[2]; r=W/k; return im.transform((W,W),Image.AFFINE,(1/k,0,e[0]-300/k,0,1/k,e[1]-210/k),Image.BICUBIC,fillcolor=(243,234,222))
c=[f.crop((g%4*n,g//4*n,g%4*n+n,g//4*n+n)) for g in G]; rest=near(c[0]); out=Image.new('RGB',(W*4,W*4))
for i in range(8):
    x0=i%4*512; y0=i//4*560; cell=Image.new('RGB',(2048,1152),(243,234,222)); cell.paste(art.crop((x0+(10 if i%4 else 0),y0+4,min(x0+530,2048),y0+557)),(x0+(10 if i%4 else 0),y0+4))
    A=place(cell,E[i]); e=rest if i==7 else near(c[i]); g=place(c[i],(e[0],e[1],rest[2]))
    ma,mg=mask(np.asarray(A)),mask(np.asarray(g)); ra,rg=(m&~binary_erosion(m,iterations=3) for m in (ma,mg))
    for im,row in ((A,0),(g,1)):
        p=np.asarray(im).copy(); p[rg]=(30,90,255); p[ra]=(235,20,40); out.paste(Image.fromarray(p),(i%4*W,(i//4*2+row)*W))
out.save(sys.argv[2],quality=92); print('game near eye width',rest)
