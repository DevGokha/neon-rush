"""Run from project root with blender -b -t 2 -P art/coupe.py."""
from pathlib import Path
import bpy
from mathutils import Vector

root = Path(__file__).resolve().parent.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 32
scene.cycles.use_denoising = False
scene.render.film_transparent = True
scene.render.resolution_x, scene.render.resolution_y = 112, 192
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = 'Standard'
scene.world = bpy.data.worlds.new('Midnight')
scene.world.color = (.14, .18, .32)


def material(name, rgb, metal=0, light=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bs = m.node_tree.nodes['Principled BSDF']
    bs.inputs['Base Color'].default_value = (*rgb, 1)
    bs.inputs['Metallic'].default_value = metal
    bs.inputs['Roughness'].default_value = .28
    bs.inputs['Emission Color'].default_value = (*rgb, 1)
    bs.inputs['Emission Strength'].default_value = light
    return m


paint = material('Enamel', (0, .65, .87), .38, .32)
glass = material('Smoked glass', (.008, .025, .075), .62)
carbon = material('Carbon', (.005, .008, .018))
led = material('Ice LEDs', (.6, .96, 1), light=4)
tail = material('Brake lights', (1, .003, .04), light=3)


def finish(obj, mat, radius):
    obj.data.materials.append(mat)
    bevel = obj.modifiers.new('Rounded edges', 'BEVEL')
    bevel.width, bevel.segments = radius, 3
    obj.modifiers.new('Normals', 'WEIGHTED_NORMAL')


def block(name, xyz, size, mat, radius=.02, angle=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=xyz)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler.z = angle
    finish(obj, mat, radius)


def shell(name, rings, mat, radius):
    # Each horizontal cross section specifies height, half-width, rear, nose and corner cut.
    vertices, faces = [], [tuple(reversed(range(8)))]
    for z, w, a, b, d in rings:
        base = len(vertices)
        for x, y in [(-w+d,a),(w-d,a),(w,a+d),(w,b-d),(w-d,b),(-w+d,b),(-w,b-d),(-w,a+d)]:
            vertices.append((x,y,z))
        if base:
            for i in range(8):
                j = (i+1)%8
                faces.append((base-8+i,base-8+j,base+j,base+i))
    faces.append(tuple(range(base,base+8)))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    finish(obj, mat, radius)


shell('Splitter', [(.08,1,-2,2,.21),(.22,1,-2,2,.21)],carbon,.04)
shell('Body', [(.18,.94,-2,2,.23),(.52,1,-1.98,1.98,.22),
               (.68,.87,-1.91,1.84,.26),(.73,.72,-1.8,1.58,.19)],paint,.055)
shell('Cabin', [(.7,.8,-1.47,1.04,.18),(1.04,.64,-.74,.38,.15)],glass,.045)
shell('Roof', [(1.02,.65,-.81,.44,.14),(1.09,.59,-.72,.34,.13)],paint,.04)
for side in (-1,1):
    for y in (-1.28,1.24):
        block('Tyre',(side*.92,y,.31),(.24,.69,.56),carbon,.08)
    block('Mirror',(side*.98,.48,.7),(.27,.16,.12),paint,.05,side*.38)
    block('Sill',(side*.92,-.3,.61),(.1,1.18,.09),carbon,.03)
    block('Headlight',(side*.61,1.76,.688),(.54,.14,.07),led,.03,-side*.39)
    block('Vent',(side*.42,1.32,.729),(.16,.38,.03),carbon,.01,side*.27)
    block('Tail',(side*.58,-1.94,.6),(.64,.12,.15),tail,.025,side*.12)
    block('Wing post',(side*.6,-1.75,.82),(.07,.09,.26),carbon)
    block('Wing tip',(side*.95,-1.75,.97),(.07,.31,.15),paint)
    block('Roof stripe',(side*.125,-.19,1.093),(.15,1,.01),carbon,.003)
block('Wing',(0,-1.75,.94),(1.9,.19,.08),carbon)
block('Trim',(0,-1.84,.97),(1.82,.035,.035),paint)

target = Vector((0,0,.5))
for pos, power, color in [((-4,3,6),640,(.81,.94,1)),((4,-3,4),480,(1,.62,.84)),((0,6,2),300,(.45,.7,1))]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.size, lamp.data.color = power, 4, color
    lamp.rotation_euler = (target-lamp.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,-3,10))
scene.camera = cam = bpy.context.object
cam.rotation_euler = (target-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type, cam.data.ortho_scale = 'ORTHO', 4.4
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/coupe.blend'), compress=True)
for name, color in [('cyan',(0,.65,.87)),('red',(.98,.034,.018)),('amber',(1,.35,.008))]:
    bs = paint.node_tree.nodes['Principled BSDF']
    for key in ['Base Color','Emission Color']:
        bs.inputs[key].default_value = (*color,1)
    scene.render.filepath = str(root/'cars'/f'{name}.png')
    bpy.ops.render.render(write_still=True)
