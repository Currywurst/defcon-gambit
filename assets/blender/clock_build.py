import bpy, math, os
from mathutils import Vector, Matrix

ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'..','..'))
ASSETS=os.path.join(ROOT,'assets'); MODELS=os.path.join(ASSETS,'models'); PREV=os.path.join(ASSETS,'previews')
os.makedirs(PREV,exist_ok=True)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)

def mat(n,c,metal=0,rough=.35,emit=None,strength=0):
    m=bpy.data.materials.get(n) or bpy.data.materials.new(n); m.use_nodes=True
    b=m.node_tree.nodes.get('Principled BSDF'); b.inputs['Base Color'].default_value=(*c,1); b.inputs['Metallic'].default_value=metal; b.inputs['Roughness'].default_value=rough
    if emit: b.inputs['Emission Color'].default_value=(*emit,1); b.inputs['Emission Strength'].default_value=strength
    return m
M={'Housing':mat('Housing',(.065,.075,.09),.82,.24),'Trim':mat('Trim',(.34,.39,.43),.9,.18),'Rubber':mat('Rubber',(.018,.021,.024),.05,.55),'Glass':mat('Glass',(.008,.015,.022),.7,.12),'ScreenW':mat('ScreenW',(.004,.012,.016),.1,.22,(.02,.16,.22),.05),'ScreenB':mat('ScreenB',(.016,.006,.003),.1,.22,(.22,.035,.008),.05),'LedW':mat('LedW',(0,.38,.8),.2,.18,(0,.85,1),3),'LedB':mat('LedB',(.8,.07,.015),.2,.18,(1,.33,.1),3),'GlowCyan':mat('GlowCyan',(0,.28,.5),.1,.2,(0,.75,1),2.5),'GlowOrange':mat('GlowOrange',(.65,.06,.01),.1,.2,(1,.2,.04),2.5),'Label':mat('Label',(.55,.62,.65),.75,.22),'Floor':mat('Floor',(.012,.016,.02),.15,.42)}
EXPORT=bpy.data.collections.new('CLOCK_EXPORT'); bpy.context.scene.collection.children.link(EXPORT)
PREVIEW=bpy.data.collections.new('PREVIEW_ONLY'); bpy.context.scene.collection.children.link(PREVIEW)
def move(o,c):
    for x in list(o.users_collection): x.objects.unlink(o)
    c.objects.link(o)
def cube(n,loc,dims,ma,bev=.02,parent=None,coll=EXPORT,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(location=loc,rotation=rot); o=bpy.context.object; o.name=n; o.dimensions=dims; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.data.materials.append(M[ma])
    if bev: q=o.modifiers.new('Precision bevel','BEVEL'); q.width=bev; q.segments=3; bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier=q.name)
    if parent: o.parent=parent
    move(o,coll); return o
def cyl(n,loc,r,depth,ma,verts=32,parent=None,coll=EXPORT,rot=(0,0,0),bev=.015):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts,radius=r,depth=depth,location=loc,rotation=rot); o=bpy.context.object; o.name=n; o.data.materials.append(M[ma])
    if bev: q=o.modifiers.new('Soft edge','BEVEL'); q.width=bev; q.segments=2; bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier=q.name)
    if parent: o.parent=parent
    move(o,coll); return o
def text(n,body,loc,size,ma='Label',parent=None,coll=EXPORT):
    cu=bpy.data.curves.new(n,'FONT'); cu.body=body; cu.align_x='CENTER'; cu.align_y='CENTER'; cu.size=size; cu.extrude=.006; cu.bevel_depth=.0015; o=bpy.data.objects.new(n,cu); coll.objects.link(o); o.location=loc; o.rotation_euler=(math.pi/2,0,0); o.data.materials.append(M[ma]);
    if parent:o.parent=parent
    return o

# Housing and feet
cube('Housing_Main',(0,0,.49),(2.62,.92,.78),'Housing',.09)
cube('Trim_Base',(0,-.015,.095),(2.42,.78,.12),'Trim',.035)
cube('Housing_Top',(0,.015,.91),(2.42,.78,.10),'Housing',.035)
for x in (-1.05,1.05):
    for y in (-.30,.30): cyl('RubberFoot',(x,y,.045),.12,.09,'Rubber',32,bev=.02)

# Slanted front assembly. Local -Y is outward.
root=bpy.data.objects.new('FrontAssembly',None); EXPORT.objects.link(root); root.location=(0,-.405,.59); root.rotation_euler[0]=math.radians(-22)
cube('FrontPanel',(0,0,0),(2.48,.105,.76),'Housing',.045,root)
cube('FrontTrimTop',(0,-.066,.36),(2.34,.028,.045),'Trim',.012,root)
cube('FrontTrimBottom',(0,-.066,-.36),(2.34,.028,.045),'Trim',.012,root)
for x,s in [(-.63,'W'),(.63,'B')]:
    sm='ScreenW' if s=='W' else 'ScreenB'; ac='GlowCyan' if s=='W' else 'GlowOrange'
    cube('Screen'+s+'_Surface',(x,-.078,.015),(.98,.028,.43),sm,.025,root)
    cube('GlassPane'+s,(x,-.098,.015),(.90,.008,.35),'Glass',.018,root)
    for dz in (-.255,.255): cube('Frame_'+s,(x,-.098,.015+dz),(1.08,.025,.035),'Trim',.012,root)
    for dx in (-.54,.54): cube('Frame_'+s,(x+dx,-.098,.015),(.035,.025,.50),'Trim',.012,root)
    cube('Accent_'+s,(x,-.103,-.285),(.62,.018,.018),ac,.006,root)
    e=bpy.data.objects.new('Display'+s,None); EXPORT.objects.link(e); e.parent=root; e.location=(x,-.101,.015); e.rotation_euler=(math.pi/2,0,0)
cube('CenterBridge',(0,-.11,.02),(.20,.07,.60),'Trim',.025,root)
cube('BridgeInset',(0,-.153,.02),(.145,.012,.47),'Housing',.012,root)
text('ChronoLabel','CHRONO-7',(0,-.165,.02),.04,'Label',root)

# Plungers: their origin is at the base for gameplay displacement.
for x,s,ac in [(-.78,'W','GlowCyan'),(.78,'B','GlowOrange')]:
    b=cyl('Button'+s,(x,.12,.85),.16,.10,'Rubber',48,bev=.02); b.data.transform(Matrix.Translation((0,0,.05)))
    cyl('ButtonCap'+s,(x,.12,.955),.125,.04,ac,48,bev=.014)
    cyl('Led'+s,(x+(.25 if s=='W' else -.25),.12,.96),.035,.025,'LedW' if s=='W' else 'LedB',32,bev=.006)
cyl('ToggleStem',(0,.02,.86),.045,.12,'Trim',24,bev=.008)
cube('ToggleGuard',(0,.02,.95),(.30,.16,.04),'Housing',.02)
cube('ToggleGuardAccent',(0,-.065,.95),(.18,.012,.018),'Trim',.005)
for i in range(5):
    cube('VentL_%02d'%i,(-1.315,-.12,.36+i*.10),(.018,.26,.025),'Trim',.006)
    cube('VentR_%02d'%i,(1.315,-.12,.36+i*.10),(.018,.26,.025),'Trim',.006)
for x,body,ma in [(-.63,'5:00','GlowCyan'),(.63,'4:37','GlowOrange')]: text('PreviewDigits_'+str(x),body,(x,-.104,.015),.22,ma,root,PREVIEW)

# Preview lighting and camera
scene=bpy.context.scene; scene.render.engine='CYCLES'; scene.cycles.samples=32; scene.cycles.use_denoising=True; scene.render.resolution_x=1600; scene.render.resolution_y=900; scene.render.resolution_percentage=100; scene.render.image_settings.file_format='PNG'; scene.world.use_nodes=True
bg=scene.world.node_tree.nodes.get('Background'); bg.inputs['Color'].default_value=(.004,.006,.012,1); bg.inputs['Strength'].default_value=.22
def look(o,t): o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
def light(n,loc,energy,size,col):
    bpy.ops.object.light_add(type='AREA',location=loc); o=bpy.context.object; o.name=n; o.data.energy=energy; o.data.shape='DISK'; o.data.size=size; o.data.color=col; look(o,(0,0,.45)); move(o,PREVIEW)
light('Key',(3.5,-4.5,4),1100,4,(.72,.88,1)); light('Rim',(-3.2,1.5,2.8),900,3,(.1,.35,1)); light('Warm',(2.5,.3,1.8),650,2,(1,.25,.08))
bpy.ops.object.camera_add(location=(3.45,-4.25,2.65)); cam=bpy.context.object; cam.name='Camera_Hero'; cam.data.lens=58; look(cam,(0,-.2,.58)); scene.camera=cam; move(cam,PREVIEW)
cube('PreviewFloor',(0,0,-.08),(7,6,.12),'Floor',.04,coll=PREVIEW)
def render(path): scene.render.filepath=path; bpy.ops.render.render(write_still=True)
render(os.path.join(PREV,'clock.png'))

# Export only CLOCK_EXPORT by hiding preview-only from export operator.
for o in PREVIEW.objects: o.hide_render=True
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ASSETS,'blender','clock.blend'))
bpy.ops.object.select_all(action='DESELECT')
for o in EXPORT.objects: o.select_set(True)
bpy.context.view_layer.objects.active=root
bpy.ops.export_scene.gltf(filepath=os.path.join(MODELS,'clock.glb'),export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_yup=True,export_extras=True)

# Board composition render only; board.glb is never exported with the clock.
for o in PREVIEW.objects: o.hide_render=False
try:
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS,'board.glb')); imported=list(bpy.context.selected_objects)
    bc=bpy.data.collections.new('BOARD_PREVIEW'); scene.collection.children.link(bc)
    for o in imported: move(o,bc)
except Exception as ex: print('BOARD_IMPORT_FAILED',ex)
# Move the complete clock (not only the front assembly) beside the board.
clock_rig=bpy.data.objects.new('ClockTableRig',None); PREVIEW.objects.link(clock_rig)
for o in list(EXPORT.objects):
    if o.parent is None:
        mw=o.matrix_world.copy(); o.parent=clock_rig; o.matrix_world=mw
clock_rig.location=(7.15,-.75,0.0)
cam.location=(15.0,-18.0,11.0); cam.data.lens=52; look(cam,(1.0,0.0,.15)); render(os.path.join(PREV,'clock_table.png'))

# Restore clean authoring scene and write report.
for o in PREVIEW.objects: o.hide_render=True; o.hide_viewport=True
if bpy.data.collections.get('BOARD_PREVIEW'):
    for o in bpy.data.collections['BOARD_PREVIEW'].objects: o.hide_render=True; o.hide_viewport=True
clock_rig.location=(0,0,0)
root.location=(0,-.405,.59); cam.location=(3.45,-4.25,2.65); cam.data.lens=58; look(cam,(0,-.2,.58))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ASSETS,'blender','clock.blend'))
bpy.context.view_layer.update()
def fmt(v): return [round(float(x),6) for x in v]
def od(n):
    o=bpy.data.objects[n]; return fmt(o.matrix_world.translation),fmt([math.degrees(a) for a in o.matrix_world.to_euler()])
meshes=[o for o in EXPORT.objects if o.type=='MESH']; tri=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
verts=[o.matrix_world@Vector(c) for o in meshes for c in o.bound_box]; mn=Vector((min(v.x for v in verts),min(v.y for v in verts),min(v.z for v in verts))); mx=Vector((max(v.x for v in verts),max(v.y for v in verts),max(v.z for v in verts)))
names=['DisplayW','DisplayB','ButtonW','ButtonB','LedW','LedB']; rows=[]
for n in names: rows.append('%s: location=%s; world Euler XYZ deg=%s'%(n,od(n)[0],od(n)[1]))
mats=['Housing','Trim','Rubber','Glass','ScreenW','ScreenB','LedW','LedB','GlowCyan','GlowOrange','Label']
report='''# GPT REPORT — CLOCK\n\n## Ergebnis\nHigh-polished Cold-War/Sci-Fi-Turnieruhr für DEFCON GAMBIT. Exportiert: `assets/models/clock.glb`, `assets/blender/clock.blend`; Vorschauen: `assets/previews/clock.png`, `assets/previews/clock_table.png`.\n\n## Aufbau und Maße\n- Bounding Box (Export-Geometrie): min %s, max %s, Größe %s m.\n- Gehäuse ca. 2,6 m breit, unter 1,2 m tief und unter 1,0 m hoch; Frontplatte 22° nach hinten geneigt.\n- Gebürstetes Stahlgehäuse mit Fasen, zwei versenkten Anzeige-/Rahmenmodulen, Plungern, Mittelbrücke, `CHRONO-7`, Kippschalter, Lüftungsschlitzen und vier Gummifüßen.\n- Preview-Ziffern `5:00` / `4:37` liegen nur in `PREVIEW_ONLY` und sind nicht im GLB.\n\n## Gameplay-Knoten\n%s\n`DisplayW`/`DisplayB`: +Z zeigt aus der Anzeige heraus, +X nach rechts, +Y nach oben. Button-Ursprünge liegen am Fuß; Drücken ist mit ca. -0,06 m lokaler Z-Verschiebung vorgesehen.\n\n## Materialien\n%s\n\n## Exportprüfung\n- Dreiecke: %d (Limit 40.000).\n- Knotennamen vorhanden: %s.\n- Materialnamen vorhanden: %s.\n- Keine Animation, kein Rig.\n\n## Schwächen\n- Die Anzeigen sind leere Flächen; die Laufzeit setzt die Zeit über `DisplayW`/`DisplayB`.\n- `board.glb` wird nur für die Tischvorschau importiert und nicht mit der Uhr exportiert.\n- GlTF-Materialien bleiben bewusst einfach; gebürstete Optik entsteht aus Materialaufteilung, Fasen und Beleuchtung.\n'''%(fmt(mn),fmt(mx),fmt(mx-mn),'\n'.join('- '+x for x in rows),', '.join('`'+x+'`' for x in mats),tri,', '.join(names),', '.join('`'+x+'`' for x in mats))
with open(os.path.join(ASSETS,'GPT_REPORT_CLOCK.md'),'w') as f: f.write(report)
print('CLOCK_DONE',tri,fmt(mx-mn))
