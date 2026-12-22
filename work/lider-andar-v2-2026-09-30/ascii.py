from PIL import Image
SKIN={(219,155,112),(240,185,126),(190,134,95),(194,130,101),(251,215,146)}
GOLD={(224,144,57),(255,175,38),(255,231,83),(189,118,64)}
EYE={(49,97,87),(40,71,74),(210,221,232)}
FEET={(40,40,46),(64,67,77),(74,80,91)}
DARK={(62,26,38),(88,35,47),(92,31,18),(85,45,36),(94,56,51),(89,36,51)}
def cls(p, extra=None):
    if p[3]==0: return "."
    q=p[:3]
    if extra:
        for k,v in extra.items():
            if q in v: return k
    if q in SKIN: return "S"
    if q in GOLD: return "G"
    if q in EYE: return "E"
    if q in FEET: return "F"
    if q in DARK: return "o"
    return "r"
def mapa(frames, y0=0, y1=None, x0=0, x1=None, extra=None):
    w,h=frames[0].size; y1=y1 or h; x1=x1 or w
    lines=[]
    hdr="    "+" ".join(("%-"+str(x1-x0)+"s")%("f%d"%i) for i in range(len(frames)))
    lines.append(hdr)
    for y in range(y0,y1):
        row=[]
        for f in frames:
            row.append("".join(cls(f.getpixel((x,y)),extra) for x in range(x0,x1)))
        lines.append("%3d "%y+" ".join(row))
    return "\n".join(lines)
