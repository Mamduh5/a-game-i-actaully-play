from pathlib import Path
from PIL import Image,ImageFilter,ImageDraw
import sys,statistics,json,collections,math,hashlib
base=Path(sys.argv[1])
cut,tag=sys.argv[2:4]
src=base/cut/'source'/(tag+'.png')
im=Image.open(src).convert('RGBA')
w,h=im.size
cols=4
rows=3 if tag.startswith('walk') or tag=='acting' else (2 if tag in ('turn','depthbow') else (1 if tag=='weststrike' else 4))
if cut=='nacre' and tag=='walk4':
    from pearl_matte import pearl_silhouette
    im=pearl_silhouette(im,8)
a=im.getchannel('A')
im.putalpha(a.point(lambda a:max(0,min(255,round((a-110)*255/137)))))
def divisions(alpha,parts,vertical):
    dim=alpha.height if vertical else alpha.width
    # Prefer clear gutters near the nominal boundary.
    profile=(alpha.resize((1,dim) if vertical else (dim,1),Image.Resampling.BOX))
    occupancy=list(profile.getdata())
    return [0]+[min(range(round(dim*i/parts-dim/parts*.11),round(dim*i/parts+dim/parts*.11)),key=lambda v:occupancy[v]+abs(v-dim*i/parts)*.12) for i in range(1,parts)]+[dim]
ys=divisions(im.getchannel('A'),rows,True)
def main_contour(tile):
 from PIL import ImageChops
 import re
 a=tile.getchannel('A')
 m=a.point(lambda v:255 if v>=75 else 0)
 pix=m.tobytes();width,height=m.size
 roots=[];runs=[];prev=[]
 def root(i):
    while roots[i]!=i:
        roots[i]=roots[roots[i]];i=roots[i]
    return i
 for yy in range(height):
    curr=[]
    for match in re.finditer(b'\xff+',pix[yy*width:(yy+1)*width]):
        l,r=match.span();idx=len(roots);roots.append(idx)
        for pl,pr,j in prev:
            if pr>=l and pl<=r:
                roots[root(idx)]=root(j)
        runs.append((l,r,yy,idx));curr.append((l,r,idx))
    prev=curr
 if not runs:return tile
 sizes=collections.Counter()
 for l,r,yy,i in runs:sizes[root(i)]+=r-l
 biggest,count=sizes.most_common(1)[0]
 out=Image.new('L',tile.size);pen=ImageDraw.Draw(out)
 for l,r,yy,i in runs:
    if root(i)==biggest or sizes[root(i)]>count*.055:
        pen.line((l,yy,r-1,yy),fill=255)
 tile.putalpha(ImageChops.multiply(a,out.filter(ImageFilter.MaxFilter(5))))
 return tile

parts=[]
for y,yt in zip(ys,ys[1:]):
 row=im.crop((0,y,w,yt))
 xs=divisions(row.getchannel('A'),cols,False)
 for x,xt in zip(xs,xs[1:]):
    tile=main_contour(row.crop((x,0,xt,yt-y)))
    mask=tile.getchannel('A').point(lambda v:255 if v>=60 else 0)
    bbox=mask.filter(ImageFilter.MedianFilter(5)).getbbox()
    if not bbox: raise ValueError((cut,tag,x,y))
    parts.append(tile.crop(bbox))
cw,ch=320,256
sheet=Image.new('RGBA',(cols*cw,rows*ch))
def feature(tile):
    return tile.getchannel('A').point(lambda v:255 if v>=80 else 0).getbbox()
scale=min(308/max(p.width for p in parts),244/max(p.height for p in parts))
# Anatomical right and left wrist positions in a front-facing frame, then around the body.
# These local landmarks can be edited in sockets.json after viewing the native result.
hands={
'graft':[(.09,.54,.88,.56),(.23,.55,.82,.55),(.47,.57,.70,.55),(.82,.55,.16,.54),(.90,.55,.12,.54),(.83,.54,.19,.55),(.43,.54,.32,.55),(.12,.54,.79,.55)],
'molt':[(.45,.56,.94,.52),(.50,.55,.95,.53),(.61,.55,.86,.53),(.82,.55,.45,.54),(.64,.54,.10,.55),(.61,.55,.09,.54),(.48,.55,.22,.54),(.43,.55,.10,.54)],
'nacre':[(.15,.59,.71,.47),(.18,.60,.78,.50),(.36,.62,.68,.5),(.75,.58,.26,.47),(.87,.59,.20,.49),(.75,.58,.18,.50),(.48,.59,.24,.48),(.28,.58,.63,.49)]}
hand_table=hands[cut]
sockets=[]
mapper=[]
for idx,tile in enumerate(parts):
    new_size=(max(1,round(tile.width*scale)),max(1,round(tile.height*scale)))
    tile=tile.resize(new_size,Image.Resampling.LANCZOS)
    # Register torso and feet together even for asymmetric side masses.
    bottom=tile.getchannel('A').crop((0,int(tile.height*.79),tile.width,int(tile.height*.96)))
    footweights=list(bottom.resize((tile.width,1),Image.Resampling.BOX).getdata())
    mass=sum(footweights)
    center=sum(i*n for i,n in enumerate(footweights))/max(1,mass)
    offset=max(3,min(cw-3-tile.width,round(cw*.5-center)))
    bottom_y=ch-5-tile.height
    row,col=divmod(idx,cols)
    face=(6 if tag=='weststrike' else row*4 if tag=='depthbow' else idx if tag=='turn' else int(tag[4:]) if tag.startswith('walk') and len(tag)>4 else 1 if tag in ('walk','acting') else row*2+int(tag.startswith('diagonal')))
    fx,fy,lx,ly=hand_table[face]
    right=[offset+round(tile.width*fx),bottom_y+round(tile.height*fy)]
    mask=Image.new('L',tile.size)
    marked=[]
    left=[offset+round(tile.width*lx),bottom_y+round(tile.height*ly)]
    cyan=[]
    if tag.endswith(('strike','bow')):
        px=tile.load(); m=mask.load()
        for py in range(tile.height):
            for xx in range(tile.width):
                r,g,b,a=px[xx,py]
                if a>85 and r>112 and b>92 and r>g*1.45+22 and b>g*1.5+16 and b>r*.52:
                    marked.append((xx,py));m[xx,py]=255
                elif tag.endswith('bow') and a>85 and g>116 and b>116 and (g+b)/2>r*1.55+21 and abs(g-b)<68:
                    cyan.append((xx,py));m[xx,py]=255
        if len(cyan)>=3:
            left=[offset+round(statistics.median(x for x,y in cyan)),bottom_y+round(statistics.median(y for x,y in cyan))]
        if len(marked)>=3:
            right=[offset+round(statistics.median(x for x,y in marked)),bottom_y+round(statistics.median(y for x,y in marked))]
            # Remove registration pigment using adjacent painted skin; retain the alpha boundary.
            expanded=mask.filter(ImageFilter.MaxFilter(3))
            soft=tile.convert('RGB').filter(ImageFilter.MedianFilter(7))
            out=Image.composite(soft,tile.convert('RGB'),expanded)
            # Some large markers extend beyond the median kernel.
            xp=out.load(); old=tile.load()
            for x,y in marked+cyan:
                for rad in (3,5,8,12):
                    hits=[old[nx,ny] for nx,ny in [(x+rad,y),(x-rad,y),(x,y+rad),(x,y-rad)] if 0<=nx<tile.width and 0<=ny<tile.height and expanded.getpixel((nx,ny))<30 and old[nx,ny][3]>180]
                    if hits:
                        xp[x,y]=tuple(round(statistics.median(p[j] for p in hits)) for j in range(3))
                        break
            out.putalpha(tile.getchannel('A'));tile=out
    # Landmark for compositing travel legs under a separately aimed upper body.
    belt_y=round(tile.height*(0.52 if cut!='nacre' else 0.535))
    near=tile.getchannel('A').crop((0,belt_y,tile.width,belt_y+1))
    connected=[(m.start(),m.end()) for m in __import__('re').finditer(b'\xff+',near.point(lambda a:255 if a>96 else 0).tobytes())]
    spans=[r for r in connected if r[1]-r[0]>=4]
    mid=round(center)
    if spans:
        match=min(spans,key=lambda r:abs((r[0]+r[1])/2-center)-min(22,(r[1]-r[0])/3))
        mid=(match[0]+match[1])//2
    # Pick the visible support sole. Preserve its identity between drawings in a half-stride.
    soles=[]
    shoe=tile.getchannel('A')
    for sx in range(tile.width):
        vertical=shoe.crop((sx,0,sx+1,tile.height)).point(lambda a:255 if a>115 else 0).getbbox()
        if vertical and vertical[3]>tile.height*.90: soles.append((sx,vertical[3]-1))
    runs=[]
    for sx,sy in soles:
        if not runs or sx>runs[-1][-1][0]+1:runs.append([])
        runs[-1].append((sx,sy))
    viable=[r for r in runs if len(r)>3] or runs
    if viable:
        # A contact drawing can expose both feet. At the next sample prefer the
        # sole closest to its preceding location in the moving body.
        centers=[(offset+round(statistics.median(x for x,y in r)),bottom_y+max(y for x,y in r)) for r in viable]
        if idx%6!=0 and sockets: footprint=min(centers,key=lambda pt: math.dist(pt,sockets[-1][7:9]))
        else: footprint=max(centers,key=lambda pt:pt[1])
    else: footprint=(cw//2,ch-5)
    sockets.append([*right,*left,int(face not in (5,6)),offset+mid,bottom_y+belt_y,*footprint])
    mapper.append({'index':idx,'facing':face,'markers':len(marked),'bow_grip':len(cyan),'extent':list(tile.size),'left':offset,'top':bottom_y})
    sheet.paste(tile,(cw*col+offset,ch*row+bottom_y))
sheet.save(base/cut/(tag+'.png'))
j=base/cut/'sockets.json'
s=json.loads(j.read_text()) if j.exists() else {}
s[tag]=sockets
j.write_text(json.dumps(s,indent=2)+'\n')
(base/cut/'source'/(tag+'-registration.json')).write_text(json.dumps(mapper,indent=2)+'\n')
print(cut,tag,len(parts),'register markers', [m['markers'] for m in mapper] if tag.endswith('strike') else '-')
