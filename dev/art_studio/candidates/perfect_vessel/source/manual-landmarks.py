from pathlib import Path
import json,sys
from PIL import Image
root=Path(sys.argv[1])
for cut in ('graft','molt','nacre'):
 folder=root/cut
 target=folder/'sockets.json'
 sockets=json.loads(target.read_text())
 rows=Image.open(folder/'cardinalbow.png')
 depth=Image.open(folder/'depthbow.png')
 for row,card in [(0,0),(1,2)]:
  rows.paste(depth.crop((0,row*256,1280,(row+1)*256)),(0,card*256))
  sockets['cardinalbow'][4*card:4*card+4]=sockets['depthbow'][4*row:4*row+4]
 rows.save(folder/'cardinalbow.png')
 target.write_text(json.dumps(sockets,indent=2)+'\n',newline='\n')
files=[('graft','acting',{10:(115,104),11:(121,20)}),('molt','acting',{10:(121,165),11:(248,33)}),('nacre','acting',{10:(116,126),11:(111,28)}),('graft','diagonalstrike',{8:(205,90),11:(213,93)}),('nacre','weststrike',{0:(105,93)})]
for cut,tag,changes in files:
 j=root/cut/'sockets.json';data=json.loads(j.read_text())
 for i,p in changes.items():data[tag][i][:2]=p
 j.write_text(json.dumps(data,indent=2)+'\n',newline='\n')
# Replace exactly the west profile row where the source had shown a right-going blow.
p=root/'nacre';j=p/'sockets.json';data=json.loads(j.read_text())
out=Image.open(p/'cardinalstrike.png');west=Image.open(p/'weststrike.png')
out.paste(west,(0,768));out.save(p/'cardinalstrike.png')
data['cardinalstrike'][12:16]=data['weststrike']
j.write_text(json.dumps(data,indent=2)+'\n',newline='\n')
