import bpy
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
TMP_DIR = os.path.join(ROOT, '.anim2_render')
os.makedirs(TMP_DIR, exist_ok=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 32
scene.render.resolution_x = 500
scene.render.resolution_y = 500
scene.render.resolution_percentage = 100
scene.render.film_transparent = False
action_name = os.environ.get('ANIM2_ACTION')
out_name = os.environ.get('ANIM2_OUT')
frames = [int(x) for x in os.environ.get('ANIM2_FRAMES', '').split(',')]
if out_name == 'pawn_promote':
    # The 0.25 m lift otherwise clips the airborne end pose in the square crop.
    scene.camera.data.lens *= 0.72
rig = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
rig.animation_data.action = bpy.data.actions[action_name]
for i, frame in enumerate(frames):
    scene.frame_set(frame)
    scene.render.filepath = os.path.join(TMP_DIR, '%s_%d.png' % (out_name, i))
    bpy.ops.render.render(write_still=True)
print('PREVIEW RENDER COMPLETE', out_name)
