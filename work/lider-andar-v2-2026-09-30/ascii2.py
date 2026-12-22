import colorsys
def cls(p):
    r,g,b,a=p
    if a==0: return "."
    if a<255: return ","
    h,s,v=colorsys.rgb_to_hsv(r/255,g/255,b/255); H=h*360
    if v<0.25: return "o"
    if s<0.12 and v>0.85: return "W"
    if s<0.2: return "F"
    if (H<35 or H>345) and s<0.45 and v>0.8: return "S"
    if 18<=H<=65 and s>=0.45 and v>=0.5: return "G"
    if 18<=H<=40 and v<0.75: return "g"
    if 260<=H<=330: return "P"
    return "r"
def mapa(frames, y0, y1, x0, x1):
    out=[]
    for y in range(y0,y1):
        out.append("%3d "%y+" ".join("".join(cls(f.getpixel((x,y))) for x in range(x0,x1)) for f in frames))
    return "\n".join(out)
