# Proportion blockout only (reference, never game art). 1 Blender unit = 1 game pixel.
import bpy, math, sys
W, H, D, ELEV = 48, 52, 18, 30          # picture size, bed depth, camera tilt
def render(W, H, D, out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    e = math.radians(ELEV)
    top = (H - 1 - D * math.sin(e)) / math.cos(e)   # post height that fills the picture
    def box(x0, x1, y0, y1, z0, z1, g):
        bpy.ops.mesh.primitive_cube_add(size=1, location=((x0+x1)/2, (y0+y1)/2, (z0+z1)/2))
        o = bpy.context.object; o.scale = (x1-x0, y1-y0, z1-z0); o.color = (g, g, g, 1)
    hw, post = W/2 - 1, 3
    for x in (-hw, hw - post):
        for y in (0, D - post):
            box(x, x+post, y, y+post, 0, top, 0.22)
    for z in (top*0.14, top*0.62):
        box(-hw, hw, 0, D, z, z+3, 0.14)                       # frame
        box(-hw+post, hw-post, 1, D-1, z+3, z+7, 0.42)         # blanket
        box(-hw+post, -hw+post+10, 2, D-2, z+7, z+9, 0.85)     # pillow
        box(-hw, hw, D-post, D, z+10, z+12, 0.22)              # back rail
    lx = hw - 14                                               # ladder at the foot end
    for x in (lx, lx+9):
        box(x, x+2, -2, 0, 0, top*0.82, 0.55)
    for i in range(1, 6):
        z = i * top*0.82/6
        box(lx+2, lx+9, -2, 0, z, z+2, 0.55)
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = max(W, H)
    c = bpy.data.objects.new("c", cam); sc.collection.objects.link(c); sc.camera = c
    # aim so the front feet of the posts sit on the bottom row
    zc = (H/2) / math.cos(e)
    dist = 300
    c.location = (0, -dist*math.cos(e), zc + dist*math.sin(e))
    c.rotation_euler = (math.radians(90) - e, 0, 0)
    sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading; sh.light = "STUDIO"; sh.color_type = "OBJECT"
    sc.display.render_aa = "OFF"
    sc.view_settings.view_transform = "Standard"
    sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y = W, H
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.filepath = out
    bpy.ops.render.render(write_still=True)
import os
here = os.path.dirname(os.path.abspath(__file__))
for name, w, h, d in (("bunk_40x48", 40, 48, 15), ("bunk_44x50", 44, 50, 16), ("bunk_48x52", 48, 52, 18)):
    render(w, h, d, f"{here}/../blender/{name}.png")
