"""Remove the neutral exterior haze from the Anchorite north gait master."""
from PIL import Image, ImageChops, ImageFilter, ImageDraw

def pearl_silhouette(tile, threshold=10):
    # The north study includes neutral silver paint outside the figure.
    # Keep colored anatomical edges, then fill the enclosed shell highlights.
    r,g,b,a = tile.split()
    rgb_max = ImageChops.lighter(r, ImageChops.lighter(g,b))
    rgb_min = ImageChops.darker(r, ImageChops.darker(g,b))
    chroma = ImageChops.subtract(rgb_max, rgb_min).point(lambda c: 255 if c>threshold else 0)
    mask = ImageChops.multiply(chroma, a.point(lambda v: 255 if v>=142 else 0))
    mask = mask.filter(ImageFilter.MedianFilter(3)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
    mask = mask.crop((-1,-1,mask.width+1,mask.height+1))
    ImageDraw.floodfill(mask,(0,0),128)
    mask = mask.point(lambda p: 0 if p==128 else 255).crop((1,1,tile.width+1,tile.height+1))
    mask = mask.filter(ImageFilter.GaussianBlur(0.60))
    result=tile.copy()
    result.putalpha(ImageChops.multiply(a,mask))
    return result
