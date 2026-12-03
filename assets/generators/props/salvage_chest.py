"""Rebuild the diorama salvage chest (Blender background mode).

blender -b --python assets/generators/props/salvage_chest.py
Pass --preview DIR after -- to render a closed and open study.
Also pass --clip to render turn-key animation frames.
"""
import math
import sys
from pathlib import Path
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
coll = bpy.data.collections.new('ASSET_salvage_chest')
scene.collection.children.link(coll)


def link(obj, parent=None):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    coll.objects.link(obj)
    obj.parent = parent
    return obj


def empty(name, xyz, parent=None):
    ob = link(bpy.data.objects.new(name, None), parent)
    ob.location = xyz
    return ob


def mat(name, rgb, roughness=.82, metal=0.):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    bs = m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value = (*rgb, 1)
    bs.inputs['Roughness'].default_value = roughness
    bs.inputs['Metallic'].default_value = metal
    return m


wood = [mat('Driftwood • ' + n, c) for n, c in [
    ('amber', (.40, .202, .090)), ('gold', (.52, .295, .125)),
    ('ochre', (.32, .145, .064)), ('end grain', (.22, .099, .045))]]
lining = mat('Wood • shaded interior', (.10, .046, .025))
iron = mat('Iron • sea green', (.11, .177, .155), .76, .18)
brass = mat('Brass • weathered', (.60, .371, .124), .57, .22)
root = empty('SalvageChest', (0, 0, 0))
lid = empty('SOCKET_LID', (0, -.378, .55), root)


def mesh(name, verts, faces, material, parent, bevel=0.):
    m = bpy.data.meshes.new(name)
    m.from_pydata(verts, [], faces)
    m.update()
    o = link(bpy.data.objects.new(name, m), parent)
    o.data.materials.append(material)
    if bevel:
        bevel_modifier = o.modifiers.new('Carved edges', 'BEVEL')
        bevel_modifier.width = bevel
        bevel_modifier.segments = 1
        bpy.ops.object.select_all(action='DESELECT')
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=bevel_modifier.name)
    return o


def box(name, xyz, dims, material, parent=root, bevel=.012):
    x, y, z = (d / 2 for d in dims)
    v = [(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),
         (-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]
    o = mesh(name, v, [(0,3,2,1),(4,5,6,7),(0,1,5,4),
                      (1,2,6,5),(2,3,7,6),(3,0,4,7)], material, parent, bevel)
    o.location = xyz
    return o


box('Interior floor', (0, 0, .095), (1.27, .71, .12), lining)
for i, z in enumerate((.167, .301, .435)):
    for side, y in [('bow', .348), ('stern', -.348)]:
        box(f'{side} plank {i+1}', (0,y,z), (1.26,.105,.13), wood[(i+1)%3])
    for side, x in [('port', -.603), ('starboard', .603)]:
        box(f'{side} plank {i+1}', (x,0,z), (.104,.62,.13), wood[i%3])
for x in (-.482, .482):
    box('Raised skid', (x,0,.043), (.15,.78,.086), wood[3])
    for y in (-.406,.406):
        box('Iron body strap', (x,y,.31), (.102,.028,.409), iron)
        for z in (.17,.444):
            box('Rivet', (x,y*1.035,z), (.034,.021,.034), brass, bevel=.009)
for y in (-.355,.355):
    box('Rim long', (0,y,.505), (1.275,.112,.052), wood[3])
for x in (-.607,.607):
    box('Rim short', (x,0,.505), (.097,.62,.052), wood[3])
box('Latch receiver', (0,.413,.432), (.158,.062,.139), iron, bevel=.018)
box('Dark lock slit', (0,.447,.421), (.031,.012,.051), lining, bevel=.005)

# An arch split into five large bevelled boards, not a textured box.
profile = [(-.405,.014),(-.289,.119),(-.123,.174),(.123,.177),(.286,.123),(.405,.017)]
def slab(name, left, right, a, b, matl, rise=0., thickness=.042):
    y0,z0=a
    y1,z1=b
    y0+=.378
    y1+=.378
    z0+=rise
    z1+=rise
    v=[(left,y0,z0),(right,y0,z0),(right,y1,z1),(left,y1,z1),
       (left,y0,z0-thickness),(right,y0,z0-thickness),
       (right,y1,z1-thickness),(left,y1,z1-thickness)]
    return mesh(name,v,[(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],matl,lid,.005)

for i, (a,b) in enumerate(zip(profile,profile[1:])):
    slab(f'Crown plank {i+1}', -.65,.65,a,b,wood[(i+1)%3])
    for x in (-.482,.482):
        slab('Crown strap',x-.047,x+.047,a,b,iron,.027,.029)
for side, x in [('port', -.643), ('starboard', .643)]:
    cap=[(x,y+.378,z-.037) for y,z in profile] + [(x,.783,-.034),(x,-.027,-.034)]
    mesh(side+' end grain',cap,[tuple(range(len(cap))) if x<0 else tuple(reversed(range(len(cap))))],wood[3],lid)
box('Brass latch flap', (0,.806,-.041), (.145,.051,.125), brass, lid, .019)
box('Latch grip', (0,.842,-.018), (.092,.033,.042), iron, lid, .01)
empty('SOCKET_CONTENT', (0,0,.16),root)
empty('ANCHOR_APPROACH', (0,.92,0),root)
empty('ANCHOR_OPEN', (0,.447,.527),root)
empty('ANCHOR_REACH', (0,.045,.36),root)
empty('ANCHOR_GRIP', (0,.853,-.014),lid)

bpy.ops.object.select_all(action='DESELECT')
for obj in coll.all_objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = root
source = ROOT / 'assets/source/props/salvage_chest.blend'
output = ROOT / 'assets/models/props/salvage_chest.glb'
source.parent.mkdir(parents=True, exist_ok=True)
output.parent.mkdir(parents=True, exist_ok=True)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(source), compress=False)
bpy.ops.export_scene.gltf(filepath=str(output), export_format='GLB', use_selection=True,
                          export_animations=False, export_yup=True)

if '--preview' in sys.argv:
    dest=Path(sys.argv[sys.argv.index('--preview')+1])
    dest.mkdir(parents=True, exist_ok=True)
    def look(obj, p):
        obj.rotation_euler=(Vector(p)-obj.location).to_track_quat('-Z','Y').to_euler()
    floor = box('Backdrop', (0,0,-.055), (200,200,.1),
                mat('Sand',(.52,.392,.239)), None, 0)
    bpy.ops.object.camera_add(location=(2.65,4.3,3.7))
    cam=bpy.context.object
    look(cam,(0,0,.48))
    cam.data.type='ORTHO'
    cam.data.ortho_scale=2.80
    scene.camera=cam
    scene.render.engine='CYCLES'
    scene.cycles.samples=24
    scene.cycles.use_denoising=False
    scene.render.threads_mode='FIXED'
    scene.render.threads=4
    scene.world=bpy.data.worlds.new('Sea air')
    scene.world.use_nodes=True
    scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.62,.72,.83,1)
    scene.world.node_tree.nodes['Background'].inputs[1].default_value=.32
    for name,xyz,power,radius in [('Sun',(2,1,5),510,3.5),('Bounce',(-3,-2,3),200,4)]:
        bpy.ops.object.light_add(type='AREA',location=xyz)
        light=bpy.context.object
        light.name=name
        light.data.energy=power
        light.data.shape='DISK'
        light.data.size=radius
        look(light,(0,0,.3))
    scene.render.resolution_x=700
    scene.render.resolution_y=500
    scene.render.resolution_percentage=100
    for name,angle in [('closed',0),('open',104)]:
        lid.rotation_euler.x=math.radians(angle)
        scene.render.filepath=str(dest/f'{name}.png')
        bpy.ops.render.render(write_still=True)

    if '--clip' in sys.argv:
        scene.cycles.samples=14
        scene.render.resolution_x=480
        scene.render.resolution_y=360
        for frame in range(17):
            t=frame/16
            lid.rotation_euler.x=math.radians(104)*t*t*(3-2*t)
            scene.render.filepath=str(dest/f'lid-{frame:03d}.png')
            bpy.ops.render.render(write_still=True)
