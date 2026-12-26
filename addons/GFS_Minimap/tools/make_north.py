"""Draws GFS_Minimap/Media/north.tga: the north marker of a rotating map, pointing inwards.

The picture is as large as the whole map (256 units, 107 of them the ring's radius), the marker at its
top, because the game rotates it around its centre. Needs numpy and cairocffi (or pycairo).
Usage, from addons/GFS_Minimap: python3 tools/make_north.py GFS_Minimap/Media/north.tga
"""
try:
    import cairo
except ImportError:
    import cairocffi as cairo
import math, struct, sys
import numpy as np
N=512; S=N/256.0   # drawn for 256 units
su=cairo.ImageSurface(cairo.FORMAT_ARGB32,N,N); c=cairo.Context(su)
c.scale(S,S); c.translate(128,128); c.set_line_join(cairo.LINE_JOIN_ROUND)
def tri(hw,top,tip):
    # outer edge follows the ring; y grows downwards
    a=math.asin(hw/top)
    c.new_path(); c.arc(0,0,top,-math.pi/2-a,-math.pi/2+a); c.line_to(0,-tip); c.close_path()
def grad(y0,y1,a,b):
    g=cairo.LinearGradient(0,-y0,0,-y1); g.add_color_stop_rgb(0,*a); g.add_color_stop_rgb(1,*b); return g
tri(17,105,82); c.set_source_rgba(.10,.06,.03,1); c.set_line_width(3); c.stroke_preserve(); c.fill()
tri(15.6,104.3,83.4); c.set_source(grad(104,83,(.80,.60,.38),(.52,.34,.19))); c.fill()
tri(9.4,101.8,89.2); c.set_source_rgba(.13,.08,.04,1); c.set_line_width(1); c.stroke_preserve(); c.fill()
tri(7.2,100.9,91); c.set_source(grad(101,90,(.50,.35,.21),(.70,.50,.30))); c.fill()
su.flush()
a=np.frombuffer(bytes(su.get_data()),np.uint8).reshape(N,su.get_stride()//4,4)[:, :N].astype(np.float32)
al=a[...,3:4]; rgb=np.where(al>0,a[...,:3]*255/np.maximum(al,1),0).clip(0,255)
out=np.concatenate([rgb,al],2).round().astype(np.uint8) # BGRA straight alpha
# bottom-up, 32 bits, uncompressed
open(sys.argv[1],'wb').write(struct.pack('<BBBHHBHHHHBB',0,0,2,0,0,0,0,0,N,N,32,8)+out[::-1].tobytes())
