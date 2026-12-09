"""Follow the stance foot through each half stride from heel-strike to toe-off."""
from pathlib import Path
import sys, json, math, statistics
from PIL import Image
root=Path(sys.argv[1])
for cut in ("graft","molt","nacre"):
    folder=root/cut
    target=folder/"sockets.json"
    poses=json.loads(target.read_text())
    for h in range(8):
        key="walk"+("" if h==1 else str(h))
        frame=Image.open(folder/(key+".png")).getchannel("A")
        options=[]
        for i in range(12):
            x=(i%4)*320;y=i//4*256
            cell=frame.crop((x,y,x+320,y+256))
            pix=cell.load()
            runs=[]
            for col in range(320):
                sole=next((yy for yy in range(255,194,-1) if pix[col,yy]>145),None)
                if sole is None: continue
                if not runs or col>runs[-1][-1][0]+1:runs.append([])
                runs[-1].append((col,sole))
            feet=[(round(statistics.median(x for x,y in r)),max(y for x,y in r)) for r in runs if len(r)>4]
            options.append(feet or [tuple(poses[key][i][7:9])])
        # In screen coordinates x increases east, y increases toward the camera.
        dx=math.sin(h*math.pi/4);dy=math.cos(h*math.pi/4)
        for half in (0,6):
            paths=[]
            for j in range(6):
                advancing=dx*14;depth=dy*2
                new=[]
                for x,y in options[half+j]:
                    if j==0:
                        cost=-(x-160)*dx*.55-(y-245)*dy*.3
                        new.append((cost,[(x,y)]));continue
                    best=(float("inf"),[])
                    for cost,path in paths:
                        px,py=path[-1]
                        step=math.hypot((x-px+advancing)*.74,y-py+depth)
                        next_cost=cost+step+.52*max(0,(x-px)*dx+(y-py)*dy)
                        if next_cost<best[0]:best=(next_cost,path+[(x,y)])
                    new.append(best)
                paths=new
            _,points=min(paths,key=lambda pair:pair[0])
            for j,pt in enumerate(points):poses[key][half+j][7:9]=pt
    target.write_text(json.dumps(poses,indent=2)+"\n",newline="\n")
