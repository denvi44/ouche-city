import sys, os
THEME=os.environ.get('THEME','win')
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
from scipy import ndimage as ndi
TITLE=sys.argv[1]; SUB=sys.argv[2]; SCRIPT=sys.argv[3]; OUT=sys.argv[4]
W,H=1600,820
def text_mask(txt,font_path,size,pos,index=0,spacing=0,stretch=1.0):
    f=ImageFont.truetype(font_path,size,index=index)
    m=Image.new('L',(6000,H),0)
    d=ImageDraw.Draw(m)
    x,y=pos
    if spacing==0:
        d.text((x,y),txt,font=f,fill=255,anchor='ls')
    else:
        for ch in txt:
            d.text((x,y),ch,font=f,fill=255,anchor='ls'); x+=f.getlength(ch)+spacing
    return np.asarray(m)>128
def dil(mask,r): return ndi.distance_transform_edt(~mask)<=r
def ero(mask,r): return ndi.distance_transform_edt(mask)>r
# --- titre : Impact (ou TITLE_FONT, ex. Anton hors macOS), étiré en hauteur comme sur les autres logos
tm=text_mask(TITLE,os.environ.get('TITLE_FONT','/System/Library/Fonts/Supplemental/Impact.ttf'),400 if len(TITLE)<=9 else 190,(10,560),spacing=4)
ys,xs=np.where(tm); 
tw=xs.max()-xs.min(); 
# recentre et étire verticalement
sub=Image.fromarray((tm*255).astype(np.uint8)).crop((xs.min(),ys.min(),xs.max()+1,ys.max()+1))
target_w=1280 if len(TITLE)<=9 else 1400
scale=target_w/sub.size[0]
sub=sub.resize((target_w,int(sub.size[1]*scale*1.12)),Image.LANCZOS)
tmask=np.zeros((H,W),bool)
ox=(W-target_w)//2; oy=90
arr=np.asarray(sub)>128
tmask[oy:oy+arr.shape[0],ox:ox+arr.shape[1]]=arr
ty0=oy; ty1=oy+arr.shape[0]
# --- sous-titre néon (script)
fp,idx=SCRIPT.split('|'); 
sm=text_mask(SUB,fp,170,(40,560),index=int(idx))
ys2,xs2=np.where(sm)
sub2=Image.fromarray((sm*255).astype(np.uint8)).crop((xs2.min(),ys2.min(),xs2.max()+1,ys2.max()+1))
sw=min(1000,sub2.size[0]*1.0)
sc2=sw/sub2.size[0]
sub2=sub2.resize((int(sub2.size[0]*sc2),int(sub2.size[1]*sc2)),Image.LANCZOS)
smask=np.zeros((H,W),bool)
a2=np.asarray(sub2)>128
sx=(W-a2.shape[1])//2+60; sy=ty1-70
smask[sy:sy+a2.shape[0],sx:sx+a2.shape[1]]=a2
smask=dil(smask,3.2)      # graisse : les autres sous-titres néon sont plus épais
# --- couches
union_out=dil(tmask,16)|dil(smask,10)
sticker=dil(union_out,22)
sticker=ndi.binary_fill_holes(sticker)
img=np.zeros((H,W,4),float)
def paint(mask,color,alpha=1.0):
    global img
    m=mask[...,None]
    col=np.array(list(color)+[255.0])
    img=np.where(m,col*alpha+img*(1-alpha) if alpha<1 else col,img)
paint(sticker,(255,255,255))
paint(dil(tmask,16),(48,18,78))                      # contour violet sombre
paint(dil(tmask,3)&~ero(tmask,0),(255,140,20))       # liseré orange
# dégradé « coucher de soleil » dans les lettres
rows=np.arange(H)
t=np.clip((rows-ty0)/max(ty1-ty0,1),0,1)
stops=[(0.0,(205,25,125)),(0.30,(240,70,60)),(0.46,(255,150,20)),(0.50,(255,225,150)),(0.505,(150,10,105)),(0.75,(200,30,95)),(1.0,(255,150,20))]
if THEME=='fail':
    stops=[(0.0,(105,40,150)),(0.30,(170,40,110)),(0.46,(225,70,60)),(0.50,(245,190,170)),(0.505,(70,20,95)),(0.75,(130,25,85)),(1.0,(225,95,45))]
NEON=(0,232,255) if THEME!='fail' else (255,80,125)
NEONC=(170,255,255) if THEME!='fail' else (255,200,215)
def grad(v):
    for (p0,c0),(p1,c1) in zip(stops,stops[1:]):
        if v<=p1:
            u=0 if p1==p0 else (v-p0)/(p1-p0)
            return [c0[i]+(c1[i]-c0[i])*u for i in range(3)]
    return list(stops[-1][1])
gcol=np.array([grad(v) for v in t])
fill=np.zeros((H,W,3)); fill[:]=gcol[:,None,:]
inner=ero(tmask,3)
img[inner,:3]=fill[inner]; img[inner,3]=255
# néon : halo cyan, contour sombre, cœur clair
halo=ndi.gaussian_filter(smask.astype(float),14)
halo=np.clip(halo*2.2,0,1)
hm=(halo>0.05)&~smask
img[...,:3]=np.where(hm[...,None],img[...,:3]*(1-halo[...,None]*0.7)+np.array(list(NEON))*halo[...,None]*0.7,img[...,:3])
paint(dil(smask,7)&~dil(tmask,0),(40,15,70))
# le sous-titre passe devant le titre
paint(dil(smask,7),(40,15,70))
paint(smask,NEON)
core=ero(smask,3)
paint(core,NEONC)
alpha=ndi.gaussian_filter(sticker.astype(float),1.0)
img[...,3]=np.where(sticker,255,0)*1.0
out=Image.fromarray(img.clip(0,255).astype(np.uint8),'RGBA')
al=Image.fromarray((alpha*255).astype(np.uint8))
out.putalpha(al)
bb=out.getbbox(); out=out.crop(bb)
out.save(OUT); print(out.size)
