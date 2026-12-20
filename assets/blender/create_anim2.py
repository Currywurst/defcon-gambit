import bpy
import os
import math
from mathutils import Euler

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
BLENDER_DIR = os.path.join(ROOT, 'blender')
MODEL_DIR = os.path.join(ROOT, 'models')
PREVIEW_DIR = os.path.join(ROOT, 'previews')
TMP_DIR = os.path.join(ROOT, '.anim2_render')
os.makedirs(TMP_DIR, exist_ok=True)


def set_pose(pb, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    pb.location = loc
    pb.rotation_mode = 'XYZ'
    pb.rotation_euler = Euler(rot, 'XYZ')
    pb.scale = scale


def key_all(arm, frame):
    for pb in arm.pose.bones:
        pb.keyframe_insert('location', frame=frame, group=pb.name)
        pb.keyframe_insert('rotation_euler', frame=frame, group=pb.name)
        pb.keyframe_insert('scale', frame=frame, group=pb.name)


def new_action(arm, name, frames, pose_fn):
    act = bpy.data.actions.get(name) or bpy.data.actions.new(name)
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = act
    # Blender 4/5 uses an explicit slot for keying newly-created actions.
    if hasattr(act, 'slots') and len(act.slots) and hasattr(arm.animation_data, 'action_slot'):
        arm.animation_data.action_slot = act.slots[0]
    for layer in list(act.layers):
        for strip in list(layer.strips):
            layer.strips.remove(strip)
    for fc in list(getattr(act, 'fcurves', [])):
        act.fcurves.remove(fc)
    for frame in frames:
        # Evaluate the previous key before applying the new pose.  Calling
        # frame_set after changing the pose would overwrite the pose with the
        # action's currently evaluated (still empty) values.
        bpy.context.scene.frame_set(frame)
        pose_fn(arm, frame)
        key_all(arm, frame)
    return act


def king_pose(arm, f):
    # Pose is deliberately staged in three readable beats, ending collapsed.
    for pb in arm.pose.bones:
        set_pose(pb)
    if f <= 20:
        t = f / 20.0
        arm.pose.bones['Root'].location.y = -0.035 * t
        arm.pose.bones['Body'].rotation_euler.x = -0.16 * t
        arm.pose.bones['Head'].rotation_euler.x = 0.22 * t
        arm.pose.bones['Sword'].rotation_euler.z = -0.28 * t
    elif f <= 45:
        t = (f - 20) / 25.0
        arm.pose.bones['Root'].location.y = -0.035
        arm.pose.bones['Body'].rotation_euler.x = -0.16 + 0.48 * t
        arm.pose.bones['Head'].rotation_euler.x = 0.22 + 0.18 * t
        arm.pose.bones['Leg.L'].rotation_euler.x = -0.65 * t
        arm.pose.bones['Leg.R'].rotation_euler.x = 0.65 * t
        s = arm.pose.bones['Sword']
        s.location = (0.08 * t, -0.14 * t, -0.22 * t)
        s.rotation_euler = Euler((0.2 * t, 0, -1.35 * t), 'XYZ')
    else:
        t = (f - 45) / 30.0
        arm.pose.bones['Root'].location.y = -0.035
        arm.pose.bones['Body'].rotation_euler.x = 0.32 + 0.72 * t
        arm.pose.bones['Head'].rotation_euler.x = 0.40 + 0.72 * t
        arm.pose.bones['Leg.L'].rotation_euler.x = -0.65
        arm.pose.bones['Leg.R'].rotation_euler.x = 0.65
        arm.pose.bones['Arm.L'].rotation_euler.x = 0.25 * t
        arm.pose.bones['Arm.R'].rotation_euler.x = 0.25 * t
        s = arm.pose.bones['Sword']
        s.location = (0.08, -0.14, -0.22)
        s.rotation_euler = Euler((0.2, 0, -1.35), 'XYZ')


def pawn_pose(arm, f):
    for pb in arm.pose.bones:
        set_pose(pb)
    if f <= 12:
        t = f / 12.0
        arm.pose.bones['Body'].rotation_euler.x = 0.18 * t
        arm.pose.bones['Leg.L'].rotation_euler.x = -0.75 * t
        arm.pose.bones['Leg.R'].rotation_euler.x = 0.75 * t
        arm.pose.bones['Rifle'].rotation_euler.x = -0.35 * t
        arm.pose.bones['Head'].rotation_euler.x = 0.12 * t
    elif f <= 30:
        t = (f - 12) / 18.0
        arm.pose.bones['Root'].location.z = 0.25 * t
        arm.pose.bones['Body'].rotation_euler.x = 0.18 * (1 - t)
        arm.pose.bones['Leg.L'].rotation_euler.x = -0.75 * (1 - t)
        arm.pose.bones['Leg.R'].rotation_euler.x = 0.75 * (1 - t)
        arm.pose.bones['Arm.L'].rotation_euler.z = -1.05 * t
        arm.pose.bones['Arm.R'].rotation_euler.z = 1.05 * t
        arm.pose.bones['Rifle'].rotation_euler.x = -0.55 * t
        arm.pose.bones['Head'].rotation_euler.x = -0.10 * t
    else:
        t = (f - 30) / 15.0
        arm.pose.bones['Root'].location.z = 0.25
        arm.pose.bones['Root'].rotation_euler.z = 2 * math.pi * t
        arm.pose.bones['Arm.L'].rotation_euler.z = -1.05
        arm.pose.bones['Arm.R'].rotation_euler.z = 1.05
        arm.pose.bones['Rifle'].rotation_euler.x = -0.55
        arm.pose.bones['Head'].rotation_euler.x = -0.10


def export_glb(path):
    bpy.ops.export_scene.gltf(
        filepath=path, export_format='GLB', export_yup=True,
        export_animations=True, export_animation_mode='ACTIONS',
        export_force_sampling=True, export_frame_step=1,
        export_skins=True, export_materials='EXPORT'
    )


def render_preview(blend_path, rig_name, action_name, frames, out_name):
    bpy.ops.wm.open_mainfile(filepath=blend_path)
    scene = bpy.context.scene
    arm = bpy.data.objects[rig_name]
    arm.animation_data.action = bpy.data.actions[action_name]
    scene.render.engine = 'BLENDER_EEVEE'
    scene.render.resolution_x = 500
    scene.render.resolution_y = 500
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = False
    paths = []
    for i, frame in enumerate(frames):
        scene.frame_set(frame)
        p = os.path.join(TMP_DIR, out_name + '_%d.png' % i)
        scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        paths.append(p)
    print('RENDERED', out_name, paths)


def build(blend_name, rig_name, action_name, frames, pose_fn):
    path = os.path.join(BLENDER_DIR, blend_name + '.blend')
    bpy.ops.wm.open_mainfile(filepath=path)
    arm = bpy.data.objects[rig_name]
    new_action(arm, action_name, frames, pose_fn)
    bpy.ops.wm.save_as_mainfile(filepath=path)
    export_glb(os.path.join(MODEL_DIR, blend_name + '.glb'))


build('king', 'kingRig', 'Checkmated', [0, 20, 45, 75], king_pose)
build('pawn', 'pawnRig', 'Promote', [0, 12, 30, 45], pawn_pose)
print('ANIM2 BUILD COMPLETE')
