"""Rebuild the staged shelter and its decorative campsite in Blender."""
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
rng = random.Random(23061)
coll = bpy.data.collections.new("ASSET_diorama_shelter")
scene.collection.children.link(coll)


def material(name, rgb):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    shader = m.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (*rgb, 1)
    shader.inputs['Roughness'].default_value = .86
    return m


def node(name, parent=None):
    o = bpy.data.objects.new(name, None)
    coll.objects.link(o)
    o.parent = parent
    return o


def mesh(name, coords, faces, mat, parent):
    m = bpy.data.meshes.new(name)
    m.from_pydata(coords, [], faces)
    m.update()
    o = bpy.data.objects.new(name, m)
    coll.objects.link(o)
    o.parent = parent
    o.data.materials.append(mat)
    return o


def ring_log(name, points, radius, mat, parent, sides=7, taper=.64, rough=.11):
    points = list(map(Vector, points))
    direction = (points[-1]-points[0]).normalized()
    axis = direction.cross(Vector((0,1,0))).normalized()
    radial = direction.cross(axis)
    verts = []
    for j, center in enumerate(points):
        t = j / (len(points)-1)
        for s in range(sides):
            angle = 2 * math.pi * s / sides
            r = radius * (1 + t*(taper-1)) * (1 + rng.uniform(-rough,rough))
            verts.append(center + r*(math.cos(angle)*axis + math.sin(angle)*radial))
    faces = [tuple(reversed(range(sides))), tuple(range(len(verts)-sides,len(verts)))]
    for j in range(len(points)-1):
        for s in range(sides):
            a = j*sides+s
            b = j*sides+(s+1)%sides
            faces.append((a,b,b+sides,a+sides))
    return mesh(name, verts, faces, mat, parent)


def branch(name,a,b,r,mat,parent):
    a,b=Vector(a),Vector(b)
    mid=a.lerp(b,.47)+Vector((rng.uniform(-.065,.065),0,rng.uniform(-.05,.05)))
    return ring_log(name,[a,mid,b],r,mat,parent)


def leaf(name, start, end, width, depth, mat, parent):
    start,end=Vector(start),Vector(end)
    d=end-start
    sideways=Vector((-d.y,d.x,0)).normalized()
    vertices=[start]
    for t,w in [(.24,.70),(.54,1),(.79,.64)]:
        c=start.lerp(end,t)
        vertices += [c+sideways*width*w, c+Vector((0,0,depth*math.sin(t*math.pi))), c-sideways*width*w]
    vertices.append(end)
    faces=[(0,1,2),(0,2,3),(1,4,5,2),(2,5,6,3),(4,7,8,5),
           (5,8,9,6),(7,10,8),(8,10,9)]
    # Explicit thickness keeps the fronds readable from below and avoids back-face culling.
    faces += [tuple(v+len(vertices) for v in reversed(f)) for f in faces[:]]
    n=len(vertices)
    vertices += [v-Vector((0,0,.024)) for v in vertices[:]]
    rim=[0,1,4,7,10,9,6,3]
    faces += [(a,a+n,b+n,b) for a,b in zip(rim,rim[1:]+rim[:1])]
    return mesh(name,vertices,faces,mat,parent)


wood=[material(n,c) for n,c in [('Warm timber',(.34,.172,.070)),('Cut wood',(.47,.263,.111)),('Weathered wood',(.244,.112,.05))]]
thatch=[material(n,c) for n,c in [('Fresh frond',(.26,.40,.084)),('Golden straw',(.49,.415,.132)),('Dry frond',(.37,.315,.108))]]
greens=[material(n,c) for n,c in [('Palm light',(.32,.51,.105)),('Palm canopy',(.185,.36,.084)),('Palm shadow',(.10,.25,.063))]]
fiber=material('Rope fiber',(.58,.389,.16))
silt=material('Camp sandy soil',(.45,.338,.195))
stone=material('Warm gray stone',(.248,.252,.208))

root=node("DioramaShelter")
groups={name:node(name,root) for name in ("CampDressing","BaseFrame","PostLeft","PostRight","SleepingArea","CrossBeam","RoofA","RoofB","RoofC")}
g=groups["CampDressing"]
verts=[(0,0,.012)]
for j in range(21):
    angle=j*math.tau/21
    r=1+rng.uniform(-.12,.12)
    verts.append((2.15*r*math.cos(angle),1.67*r*math.sin(angle),.012))
mesh("Irregular clearing",verts,[(0,j+1,(j+1)%21+1) for j in range(21)],silt,g)
for i,(x,y,s) in enumerate([(-1.72,1.34,.30),(-2.03,1.30,.19),(-1.84,1.59,.23),(1.89,1.05,.21),(2.02,1.29,.14)]):
    points=[(x,y,.008),(x+.04,y-.029,s*.50),(x+.025,y+.06,s*.84)]
    ring_log("Faceted campsite rock",points,s,stone,g,sides=6,taper=.42,rough=.21)

# Behind the shelter in the three-quarter camera, away from the active footprint.
px,py=-1.92,-1.88
palm=[(px,py,.02),(px+.08,py+.02,.75),(px+.27,py+.10,1.50),(px+.50,py+.13,2.22),(px+.77,py+.24,2.94)]
ring_log("Curving palm trunk",palm,.175,wood[2],g,sides=7,taper=.53)
for i in range(6):
    t=(i+1)/7
    j=min(int(t*4),3)
    center=Vector(palm[j]).lerp(Vector(palm[j+1]),t*4-j)
    ring_log("Palm leaf scar",[center,center+Vector((.014,0,.062))],.181-.066*t,wood[0],g,sides=7,taper=.99)
crown=Vector(palm[-1])
for i in range(8):
    a=i*math.tau/8+rng.uniform(-.12,.12)
    length=rng.uniform(.83,1.32)
    end=crown+Vector((math.cos(a)*length,math.sin(a)*length,rng.uniform(-.37,.23)))
    leaf("Broad palm frond",crown,end,rng.uniform(.17,.24),.30,greens[i%3],g)
for i,(x,y) in enumerate([(-1.64,1.68),(1.91,1.44),(-2.02,-1.28)]):
    for angle in (.1,2.1,4.2):
        leaf("Camp grass clump",(x,y,.01),(x+.30*math.cos(angle),y+.30*math.sin(angle),.29),.085,.11,greens[i%3],g)

g=groups["BaseFrame"]
for x in (-1.18,1.18):
    for y in (-.83,.83):
        branch("Foundation stake",(x,y,.02),(x+.024,y,.25),.067,wood[1],g)
    branch("Side sill",(x,-.89,.085),(x,.90,.10),.076,wood[0],g)
for y in (-.85,.85):
    branch("End sill",(-1.23,y,.087),(1.23,y,.093),.072,wood[2],g)


def post(group,x):
    for j,(y,h) in enumerate([(-.72,2.04),(.70,1.66)]):
        branch("Forked timber post",(x,y,.015),(x+.075,y+.038,h),.133,wood[j],group)
        for turn in range(3):
            z=h-.201+turn*.040
            ring_log("Post rope wrap",[(x+.067,y+.034,z),(x+.071,y+.036,z+.037)],.138-turn*.003,fiber,group,sides=8,taper=1,rough=.025)
    branch("Side diagonal brace",(x,.68,.57),(x+.045,-.55,1.73),.069,wood[0],group)

post(groups["PostLeft"],-1.03)
post(groups["PostRight"],1.02)
g=groups["CrossBeam"]
for y,h in [(-.72,1.96),(.70,1.57)]:
    branch("Lateral beam",(-1.25,y,h),(1.29,y+.025,h+.05),.108,wood[0],g)
for x in (-1.0,.04,1.06):
    branch("Roof spar",(x,-1.03,2.02),(x+.026,1.04,1.53),.065,wood[2],g)
g=groups["SleepingArea"]
for i in range(8):
    y=-.50+i*.145
    branch("Bound sleeping mat",(-.72,y,.15),(.80,y,.151),.076,[fiber,thatch[2]][i%2],g)

for stage, cx in zip(("RoofA","RoofB","RoofC"),(-.85,0,.85)):
    g=groups[stage]
    for layer in range(2):
        for j in range(4):
            x=cx-.34+j*.225+rng.uniform(-.032,.032)
            start_y=-1.08+layer*.73
            end_y=start_y+1.30+rng.uniform(-.08,.10)
            z0=2.12-.245*(start_y+1.05)+(.042 if layer==0 else 0)
            z1=2.12-.245*(end_y+1.05)-.065
            leaf("Overlapped shelter frond",(x,start_y,z0),(x+rng.uniform(-.094,.085),end_y,z1),
                 rng.uniform(.152,.182),.060,thatch[(j+layer)%3],g)

out=ROOT/"assets/models/structures"
source=ROOT/"assets/source/structures/diorama_shelter.blend"
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(source),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for o in coll.all_objects:
    o.select_set(True)
bpy.context.view_layer.objects.active=root
bpy.ops.export_scene.gltf(filepath=str(out/"diorama_shelter.glb"),export_format="GLB",use_selection=True,export_animations=False)

if "--preview" in sys.argv:
    dest=Path(sys.argv[sys.argv.index("--preview")+1])
    dest.mkdir(parents=True,exist_ok=True)
    mesh("Backdrop",[(-100,-100,-.031),(100,-100,-.031),(100,100,-.031),(-100,100,-.031)],[(0,1,2,3)],
         material("Island grass",(.24,.36,.16)),None)
    target=Vector((-.29,0,1.49))
    def orient(obj,target):
        obj.rotation_euler=(Vector(target)-obj.location).to_track_quat("-Z","Y").to_euler()
    bpy.ops.object.camera_add(location=(4.8,5.7,6.5))
    cam=bpy.context.object
    orient(cam,target)
    cam.data.type='ORTHO'
    cam.data.ortho_scale=6.9
    scene.camera=cam
    scene.world=bpy.data.worlds.new("Island fill")
    scene.world.use_nodes=True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value=(.74,.83,.96,1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value=.34
    bpy.ops.object.light_add(type='AREA',location=(1.2,3.4,5.5))
    light=bpy.context.object
    orient(light,(0,0,0))
    light.data.energy=560
    light.data.shape='DISK'
    light.data.size=4
    scene.render.engine='CYCLES'
    scene.cycles.samples=22
    scene.cycles.use_denoising=False
    scene.render.threads_mode='FIXED'
    scene.render.threads=4
    scene.render.resolution_x=850
    scene.render.resolution_y=650
    scene.render.resolution_percentage=100
    for name,hidden in [("frame",["RoofA","RoofB","RoofC"]),("complete",[])]:
        for stage in ("RoofA","RoofB","RoofC"):
            for child in groups[stage].children:
                child.hide_render=stage in hidden
        scene.render.filepath=str(dest/(name+".png"))
        bpy.ops.render.render(write_still=True)
