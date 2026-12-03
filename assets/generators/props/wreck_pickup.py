"""Build the diorama wreck crate and spyglass in Blender background mode."""
import math
import sys
from pathlib import Path
import bpy
from mathutils import Vector

PROJECT = Path(__file__).resolve().parents[3]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'


def material(name, rgb, metallic=0.0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*rgb, 1)
    p.inputs["Roughness"].default_value = .65
    p.inputs["Metallic"].default_value = metallic
    return m


def root(name):
    col = bpy.data.collections.new("ASSET_" + name)
    scene.collection.children.link(col)
    obj = bpy.data.objects.new(name, None)
    col.objects.link(obj)
    return obj, col


def finish(name, obj, r, col, m, bevel=0.0):
    obj.name = name
    if obj not in list(col.objects):
        for used in list(obj.users_collection):
            used.objects.unlink(obj)
        col.objects.link(obj)
    obj.parent = r
    obj.data.materials.append(m)
    if bevel:
        mod = obj.modifiers.new("Carved edge", "BEVEL")
        mod.width, mod.segments = bevel, 1
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj


def box(name, xyz, xyz_size, m, r, col, angle=0.0, bevel=.015):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=xyz)
    obj = bpy.context.object
    obj.dimensions = xyz_size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj = finish(name, obj, r, col, m, bevel)
    obj.rotation_euler.z = math.radians(angle)
    return obj


wood = [material(n, c) for n,c in [
    ("Wood Honey", (.42,.213,.091)), ("Wood Oak", (.31,.14,.063)),
    ("Wood Light", (.50,.275,.122)), ("Wood Endgrain", (.24,.105,.045))]]
black = material("Oxidized Iron", (.085,.119,.111), .15)
brass = material("Brass Ochre", (.74,.46,.13), .32)
teal = material("Blue Leather", (.073,.17,.179))
glass = material("Blue Lens", (.105,.55,.66), .27)

crate, cc = root("wreck_crate")
box("Deck plate", (0,0,.058), (1.50,.91,.106), wood[3],crate,cc)
for i in range(5):
    x=-.60 + i*.30
    box("Floor plank", (x,0,.13), (.29,.856,.074), wood[i%3],crate,cc)
for i,z in enumerate((.24,.38,.52)):
    for y in (-.419,.419):
        box("Side plank", (0,y,z), (1.46,.095,.132), wood[(i+1)%3],crate,cc)
    for x in (-.715,.715):
        box("End plank", (x,0,z), (.09,.79,.133), wood[i%3],crate,cc)
for x in (-.64,.64):
    for y in (-.428,.428):
        box("Corner brace", (x,y,.325), (.136,.116,.559), wood[3],crate,cc)
        for z in (.21,.48):
            box("Iron bolt",(x,y*1.14,z),(.051,.021,.047),black,crate,cc,bevel=.008)
box("Split top board", (.38,0,.574), (.67,.29,.068), wood[2],crate,cc)
box("Loose plank one", (-.82,-.66,.055), (.99,.18,.094), wood[1],crate,cc,-19)
box("Loose plank two", (-1.06,-.42,.071), (.66,.19,.092), wood[0],crate,cc,34)

scope, sc = root("salvage_spyglass")
def cylinder(name, x, length, radius, m, count=12):
    bpy.ops.mesh.primitive_cylinder_add(vertices=count, radius=radius,
        depth=length, location=(x,0,0))
    ob = bpy.context.object
    ob.rotation_euler.y = math.pi/2
    return finish(name, ob, scope, sc, m, .008)

cylinder("Main leather barrel", -.075,.52,.081,teal)
cylinder("Sliding inner barrel", -.306,.23,.060,brass)
cylinder("Eyepiece", -.420,.085,.077,black)
cylinder("Brass barrel band", -.236,.057,.093,brass)
cylinder("Broad brass objective", .229,.245,.113,brass)
cylinder("Black objective liner", .352,.061,.106,black)
cylinder("Blue objective glass", .387,.023,.082,glass)
cylinder("Back lens", -.463,.015,.044,glass)
grip=bpy.data.objects.new("ANCHOR_GRIP", None)
sc.objects.link(grip)
grip.parent=scope
grip.location=(-.08,0,0)

bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(PROJECT/"assets/source/props/wreck_pickup.blend"), compress=True)
for collection,r in [(cc,crate),(sc,scope)]:
    bpy.ops.object.select_all(action='DESELECT')
    for o in collection.all_objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active=r
    bpy.ops.export_scene.gltf(filepath=str(PROJECT/f"assets/models/props/{r.name}.glb"),
        export_format="GLB", use_selection=True, export_animations=False)

if "--preview" in sys.argv:
    out=Path(sys.argv[sys.argv.index("--preview")+1])
    out.mkdir(parents=True,exist_ok=True)
    box("Sand", (0,0,-.065), (80,80,.128), material("Sand",(.43,.42,.27)),None,cc,bevel=0)
    bpy.ops.object.camera_add(location=(1.45,4.5,5.4))
    cam=bpy.context.object
    cam.rotation_euler=(Vector((0,0,.48))-cam.location).to_track_quat("-Z","Y").to_euler()
    cam.data.type='ORTHO'
    cam.data.ortho_scale=2.90
    scene.camera=cam
    scene.world=bpy.data.worlds.new("Fill")
    scene.world.use_nodes=True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value=(.7,.8,.94,1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value=.4
    bpy.ops.object.light_add(type="AREA",location=(-1.1,1.8,4.6))
    light=bpy.context.object
    light.rotation_euler=(-light.location).to_track_quat("-Z","Y").to_euler()
    light.data.energy=485
    light.data.shape="DISK"
    light.data.size=3.5
    scope.location=(.36,0,.705)
    scope.rotation_euler.z=math.radians(12)
    scene.render.engine='CYCLES'
    scene.cycles.samples=22
    scene.cycles.use_denoising=False
    scene.render.threads_mode='FIXED'
    scene.render.threads=4
    scene.render.resolution_x=840
    scene.render.resolution_y=600
    scene.render.resolution_percentage=100
    scene.render.filepath=str(out/"Wilson_Naufragio_Luneta.png")
    bpy.ops.render.render(write_still=True)
