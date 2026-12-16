extends Node3D
const FILES=["sword_1handed","sword_2handed","dagger"]
const BODIES=["Male","Female"]
const REPORT_POSES=["Rest","Walk sample","Attack sample"]
const COLORS=[Color("c7845e"),Color("89a9cc"),Color("b1aa7d")]
var rig:Skeleton3D
var table:Dictionary
var model_index=0
var pose_index=0
var mode_index=0
var title:Label
var manikin:Node3D
var gear:Node3D
var right:BoneAttachment3D
var left:BoneAttachment3D
func _ready():
 table=JSON.parse_string(FileAccess.get_file_as_string("res://fixtures/rigs.json"))
 manikin=Node3D.new()
 add_child(manikin)
 gear=Node3D.new()
 add_child(gear)
 setup_stage()
 rebuild()
 if "--self-test" in OS.get_cmdline_user_args():self_test.call_deferred()
func scalar(t:Array,i:int)->Vector3:
 return Vector3(t[i],t[i+1],t[i+2])
func unpack(t:Array)->Transform3D:
 return Transform3D(Basis(scalar(t,0),scalar(t,3),scalar(t,6)),scalar(t,9))
func rebuild():
 for node in [manikin,gear]:
  for n in node.get_children():
   node.remove_child(n)
   n.queue_free()
 var info:Dictionary=table[BODIES[model_index]]
 rig=Skeleton3D.new()
 manikin.add_child(rig)
 rig.transform=unpack(info.transform)
 for b in info.bones:rig.add_bone(b.name)
 for i in info.bones.size():
  var b=info.bones[i]
  var t=unpack(b.rest)
  rig.set_bone_parent(i,int(b.parent))
  rig.set_bone_rest(i,t)
  rig.set_bone_pose_position(i,t.origin)
  rig.set_bone_pose_rotation(i,t.basis.orthonormalized().get_rotation_quaternion())
  rig.set_bone_pose_scale(i,t.basis.get_scale())
 if pose_index>0:
  bend("upperarm_r",Vector3.RIGHT,-.36 if pose_index==1 else -.82)
  bend("lowerarm_r",Vector3.BACK,.28 if pose_index==1 else .58)
  bend("upperarm_l",Vector3.RIGHT,.24 if pose_index==1 else -.61)
  bend("lowerarm_l",Vector3.BACK,-.25 if pose_index==1 else -.53)
 rig.force_update_all_bone_transforms()
 right=socket("hand_r")
 left=socket("hand_l")
 axis_marker(right,Color("d89b67"))
 axis_marker(left,Color("6ba8e9"))
 preview_limbs()
 add_items()
 title.text="%s  ·  %s  ·  %s\n1  меч    2  двуручник    3  два кинжала     Tab  скелет      Space  поза\nМаркеры кистей: R бронза, L синий. Синим на двуручнике отмечена точка для второй кисти."%[BODIES[model_index],REPORT_POSES[pose_index],FILES[mode_index]]
func socket(name:String)->BoneAttachment3D:
 var a=BoneAttachment3D.new()
 rig.add_child(a)
 a.bone_name=name
 return a
func bend(name:String,axis:Vector3,angle:float):
 var i=rig.find_bone(name)
 if i>=0:rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i)*Quaternion(axis,angle))
func _unhandled_key_input(event):
 if not event.pressed or event.echo:return
 if event.physical_keycode in [KEY_1,KEY_2,KEY_3]:
  mode_index=event.physical_keycode-KEY_1
 elif event.physical_keycode==KEY_TAB:
  model_index=(model_index+1)%BODIES.size()
 elif event.physical_keycode==KEY_SPACE:
  pose_index=(pose_index+1)%REPORT_POSES.size()
 else:return
 rebuild()
func material(c:Color)->StandardMaterial3D:
 var h=StandardMaterial3D.new()
 h.albedo_color=c
 h.roughness=.7
 return h
func sphere(parent:Node3D,p:Vector3,r:float,c:Color):
 var i=MeshInstance3D.new()
 var m=SphereMesh.new()
 m.radius=r
 m.height=2.*r
 i.mesh=m
 i.material_override=material(c)
 parent.add_child(i)
 i.position=p
func axis_marker(a:BoneAttachment3D,c:Color):
 sphere(a,Vector3.ZERO,.05,c)
func bone_p(key:String)->Vector3:
 var i=rig.find_bone(key)
 return rig.to_global(rig.get_bone_global_pose(i).origin)
func preview_limbs():
 var bones=[
  ["pelvis","spine_03",.145],["spine_03","neck_01",.115],
  ["spine_03","upperarm_r",.06],["spine_03","upperarm_l",.06],
  ["upperarm_r","lowerarm_r",.061],["lowerarm_r","hand_r",.045],
  ["upperarm_l","lowerarm_l",.061],["lowerarm_l","hand_l",.045],
  ["pelvis","thigh_l",.09],["pelvis","thigh_r",.09],
  ["thigh_l","calf_l",.078],["calf_l","foot_l",.06],
  ["thigh_r","calf_r",.078],["calf_r","foot_r",.06],
 ]
 for b in bones:
  if rig.find_bone(b[0])<0 or rig.find_bone(b[1])<0:continue
  var x=bone_p(b[0])
  var y=bone_p(b[1])
  var d=y-x
  if d.length()<.015:continue
  var i=MeshInstance3D.new()
  var m=CylinderMesh.new()
  m.top_radius=b[2]*.73;m.bottom_radius=b[2];m.height=d.length()
  i.mesh=m
  i.material_override=material(Color("59687a"))
  manikin.add_child(i)
  i.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())),(x+y)*.5)
 sphere(manikin,bone_p("Head")+Vector3.UP*.075,.11,Color("788596"))
func fit_asset(id:String,parent:Node3D,deg:float,mult:float)->Node3D:
 var model=load("res://assets/"+id+".gltf").instantiate()
 model.name="Weapon_"+id
 parent.add_child(model)
 model.rotation_degrees.x=deg
 model.scale=Vector3.ONE*mult
 return model
func add_items():
 # This is the iteration-zero reference, not a play-ready two-handed/dual-wield implementation.
 # Two-handed mode exposes the support contact marker so the Codex task can align the left arm.
 if mode_index==0:fit_asset("sword_1handed",right,-90.,.56)
 elif mode_index==1:
  var s=fit_asset("sword_2handed",right,-90.,.68)
  sphere(s,Vector3(0,.27,0),.055,Color("6ba8e9"))
 else:
  fit_asset("dagger",right,-90.,.48)
  fit_asset("dagger",left,-90.,.48)
func setup_stage():
 var camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=2.75
 add_child(camera)
 camera.position=Vector3(2.4,1.55,3.8)
 camera.look_at(Vector3(0.,.93,0.))
 camera.current=true
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-50.,-34.,0.)
 add_child(sun)
 var env=WorldEnvironment.new()
 var props=Environment.new()
 props.background_mode=Environment.BG_COLOR
 props.background_color=Color("222c37")
 props.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 props.ambient_light_color=Color("e1e9ff")
 props.ambient_light_energy=.55
 env.environment=props
 add_child(env)
 var floor=MeshInstance3D.new()
 var m=PlaneMesh.new()
 m.size=Vector2(12.,12.)
 floor.mesh=m
 floor.material_override=material(Color("263847"))
 add_child(floor)
 var overlay=CanvasLayer.new()
 add_child(overlay)
 title=Label.new()
 title.position=Vector2(25,18)
 title.add_theme_font_size_override("font_size",19)
 title.add_theme_constant_override("outline_size",5)
 overlay.add_child(title)
func self_test():
 var count=0
 var fails=0
 for b in 2:
  for pose in 3:
   for equip in 3:
    model_index=b;pose_index=pose;mode_index=equip
    rebuild()
    var located=rig.find_bone("hand_r")>=0 and rig.find_bone("hand_l")>=0
    var intended=right.has_node("Weapon_"+FILES[equip]) and left.has_node("Weapon_dagger")== (equip==2)
    if located and intended:count+=1
    else:fails+=1
 print("GRIP_FIXTURE_OK=",count,"  FAIL=",fails,"  (rig and attachment smoke test; not grip validation)")
 get_tree().quit(fails)
