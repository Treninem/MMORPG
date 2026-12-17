extends Node3D
const FILES=["sword_1handed","sword_2handed","dagger","shield_round","shield_square","shield_spikes","18-Geometric","19-Heirloom","27-Pattern","9-Floral","20-Leaf","22-Antler","24-Coral","26-Wooden","dagger002"]
const BODIES=["Male","Female"]
const REPORT_POSES=["Sword_Idle","Walk_Loop","Sword_Attack"]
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
const DISPLAY_DATA="res://fixtures/display.bin"
var prepared={}
var weapons={}
var ranged=false
var walking=false
var gait=0.0
const BLEND_SECONDS=.32
var shot
var ranged_keys=[]
var clip_cache={}

func weapon_path(id:String)->String:
 return "res://assets/"+id+(".gltf" if id in FILES.slice(0,6) else ".glb")

# Current weapon assets use a shared glTF metallic/roughness map (B/G).
# One shader keeps changes of emission, detail and maps uniform-only.
var finishes={}
func finish(src:StandardMaterial3D)->Material:
 if finishes.has(src):return finishes[src]
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://WeaponFinish.gdshader")
 mat.set_shader_parameter("tint",src.albedo_color)
 mat.set_shader_parameter("diffuse_map",src.albedo_texture)
 mat.set_shader_parameter("surface_map",src.metallic_texture)
 mat.set_shader_parameter("metal",src.metallic)
 mat.set_shader_parameter("rough",src.roughness)
 mat.set_shader_parameter("detail",src.normal_texture)
 mat.set_shader_parameter("strength",src.normal_scale if src.normal_enabled else 0.)
 mat.set_shader_parameter("glow",src.emission)
 mat.set_shader_parameter("energy",src.emission_energy_multiplier if src.emission_enabled else 0.)
 mat.set_shader_parameter("nearest_filter",src.texture_filter==BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS)
 finishes[src]=mat
 return mat

func _ready():
 if not cpu_cut:
  for id in FILES:weapons[id]=load(weapon_path(id))
 if not cpu_cut and FileAccess.file_exists(DISPLAY_DATA):
  prepared=FileAccess.open(DISPLAY_DATA,FileAccess.READ).get_var()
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
 segments.clear()
 contacts.clear()
 shot=null
 head_marker=null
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
 rig.force_update_all_bone_transforms()
 for side in ["_l","_r"]:
  var lower=rig.find_bone("lowerarm"+side)
  for k in range(1,4):
   var helper=rig.add_bone("sleeve%d%s"%[k,side])
   rig.set_bone_parent(helper,rig.get_bone_parent(lower))
   rig.set_bone_rest(helper,rig.get_bone_rest(lower))
   rig.reset_bone_pose(helper)
 rig.force_update_all_bone_transforms()
 pose_arms()
 right=socket("hand_r")
 left=socket("hand_l")
 axis_marker(right,Color("d89b67"))
 axis_marker(left,Color("6ba8e9"))
 preview_limbs()
 dress_lab()
 if ranged:
  shot=preload("res://Crossbow.gd").new()
  shot.mount(self)
 else:add_items()
 fit_armor()
 layer_fit=null
 if armor_on and cloth_on:
  layer_fit=preload("res://LayerFit.gd").new(rig,cloth.mesh,worn,[] if cpu_cut else prepared.get(model_index,[]))
  if cpu_cut:
   cloth.skeleton=NodePath("")
  else:
   layer_fit.bind_display(cloth)
 grip_basis=contacts[0][0].basis
 if not ranged and terrain!=0:set_ground(0)
 gait=float(walking)
 prepare_clip()
 title.text="%s  ·  %s  ·  %s\n1  меч    2  двуручник    3  два кинжала    4–6 щиты     Tab  скелет      Space  поза\nМаркеры кистей: R бронза, L синий. Синим на двуручнике отмечена точка для второй кисти."%[BODIES[model_index],REPORT_POSES[pose_index],FILES[mode_index]]
 if ranged:
  ranged_title()

func ranged_title():
  title.text="Арбалет  ·  "+BODIES[model_index]+("  ·  Шаг" if walking else "  ·  Стойка")+"  ·  G  "+SURFACES[terrain]+"\nW  шаг/стойка    Space  повтор    P  пауза    Tab  фигура    B  выход"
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
 if ranged and event.physical_keycode==KEY_G:
  set_ground((terrain+1)%SURFACES.size())
  apply_clip(clock_time)
  ranged_title()
  return
 if ranged and event.physical_keycode==KEY_W:
  walking=not walking
  ranged_title()
  return
 elif event.physical_keycode==KEY_B:
  ranged=not ranged
 elif event.physical_keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6]:
  ranged=false
  mode_index=event.physical_keycode-KEY_1
 elif event.physical_keycode in [KEY_LEFT,KEY_RIGHT]:
  ranged=false
  mode_index=posmod(mode_index+(1 if event.physical_keycode==KEY_RIGHT else -1),FILES.size())
 elif event.physical_keycode==KEY_P:
  paused=not paused
  return
 elif event.physical_keycode==KEY_C:
  cloth_on=not cloth_on
 elif event.physical_keycode==KEY_A:
  armor_on=not armor_on
 elif event.physical_keycode==KEY_TAB:
  model_index=(model_index+1)%BODIES.size()
 elif event.physical_keycode==KEY_SPACE:
  if ranged:
   clock_time=0.
   paused=false
   apply_clip(0.)
   return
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
 if not armor_on:sphere(a,Vector3.UP*PALM,.034,c)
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
  if cloth_on and not armor_on:continue
  if cloth_on and ("arm" in b[0] or "thigh" in b[0] or "calf" in b[0]):continue
  var x=bone_p(b[0])
  var y=bone_p(b[1])
  var d=y-x
  if d.length()<.015:continue
  var i=MeshInstance3D.new()
  var m=CylinderMesh.new()
  var hidden_layer=armor_on and not ("arm" in b[0] or "arm" in b[1])
  var radius=b[2]*(.63 if hidden_layer else 1.)
  m.top_radius=radius*.73
  m.bottom_radius=radius
  m.height=d.length()
  i.mesh=m
  i.material_override=material(Color("59687a"))
  manikin.add_child(i)
  segments.append([i,b[0],b[1]])
  i.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())),(x+y)*.5)
 sphere(manikin,bone_p("Head")+Vector3.UP*.075,.085 if armor_on else .11,Color("788596"))
 head_marker=manikin.get_child(-1)
const PALM=.067
# Uniform scale, local contact, pitch correction, optional secondary contact.
const PROFILES={
 "18-Geometric":[.70,Vector3(0,-.14,0),-5.],
 "19-Heirloom":[.66,Vector3(0,-.17,0),-10.],
 "27-Pattern":[.81,Vector3(0,-.13,0),-3.],
 "9-Floral":[.63,Vector3(0,-.23,0),-6.],
 "20-Leaf":[.74,Vector3(0,-.095,0),0.,Vector3(0,-.27,0)],
 "22-Antler":[.72,Vector3(-.01,-.065,0),-4.,Vector3(-.01,-.235,0)],
 "24-Coral":[.83,Vector3(0,-.1,0),-6.,Vector3(0,-.26,0)],
 "26-Wooden":[.76,Vector3(.007,-.075,0),-3.,Vector3(.007,-.24,0)],
 "dagger002":[1.9,Vector3(0,-.04,0),9.],
 "sword_1handed":[.56,Vector3(0,-.045,0),-8.],
 "sword_2handed":[.68,Vector3(0,.044,0),0.,Vector3(0,-.154,0)],
 "dagger":[.44,Vector3(0,-.012,0),12.],
 "shield_round":[.57,Vector3(0,0,-.115),0.],
 "shield_square":[.61,Vector3(0,.015,-.115),-4.],
 "shield_spikes":[.54,Vector3(0,-.02,-.115),5.]
}
var contacts=[]
func rotate_to(key:String,dir:Vector3):
 var i=rig.find_bone(key)
 var old=rig.get_bone_global_pose(i).basis.orthonormalized()
 var parent=rig.get_bone_global_pose(rig.get_bone_parent(i)).basis.orthonormalized()
 var rot=Basis(Quaternion(old.y,dir.normalized()))*old
 rig.set_bone_pose_rotation(i,(parent.inverse()*rot).orthonormalized().get_rotation_quaternion())
 rig.force_update_all_bone_transforms()

func arm(side:String,center:Vector3,forward:Vector3=Vector3.BACK):
 var upper="upperarm_"+side
 var lower="lowerarm_"+side
 var hand="hand_"+side
 var a=bone_p(upper)
 var u=a.distance_to(bone_p(lower))
 var v=bone_p(lower).distance_to(bone_p(hand))
 var wrist=center-forward*PALM
 var delta=wrist-a
 var n=delta.normalized()
 var dist=clampf(delta.length(),abs(u-v)+.001,u+v-.001)
 var along=(u*u-v*v+dist*dist)/(2.*dist)
 var lateral=bone_p("upperarm_r").direction_to(bone_p("upperarm_l"))
 var out=lateral*(-1. if side=="r" else 1.)
 var pole=(out*1.25+Vector3.DOWN+forward*.42).slide(n).normalized()
 var elbow=a+n*along+pole*sqrt(maxf(0.,u*u-along*along))
 rotate_to(upper,elbow-a)
 rotate_to(lower,wrist-bone_p(lower))
 rotate_to(hand,forward)

func pose_arms():
 var shoulder=bone_p("upperarm_r")
 var palm=Vector3(shoulder.x-.085,shoulder.y-[.30,.26,.12][pose_index],[.22,.31,.43][pose_index])
 var other=Vector3(-palm.x,palm.y,.24)
 if not ranged and PROFILES[FILES[mode_index]].size()==4:
  palm=Vector3(-.025,shoulder.y-.155,[.257,.285,.35][pose_index])
  var profile=PROFILES[FILES[mode_index]]
  other=palm+orientation(FILES[mode_index])*((profile[3]-profile[1])*profile[0])
 arm("r",palm)
 arm("l",other)

func orientation(id:String)->Basis:
 return Basis(Vector3.RIGHT,deg_to_rad([24.,43.,73.][pose_index]+PROFILES[id][2]))

func mount(id:String,joint:BoneAttachment3D,anchor:Vector3,rotation_basis:Basis):
 var data=PROFILES[id]
 if not weapons.has(id):
  weapons[id]=load(weapon_path(id))
 var model=weapons[id].instantiate()
 if not cpu_cut and not "--original-materials" in OS.get_cmdline_user_args():
  for mesh in model.find_children("*","MeshInstance3D",true,false):
   for j in mesh.mesh.get_surface_count():
    var src=mesh.mesh.surface_get_material(j)
    if src is StandardMaterial3D:mesh.set_surface_override_material(j,finish(src))
 model.name="Weapon_"+id
 joint.add_child(model)
 var world_basis=rotation_basis.scaled(Vector3.ONE*data[0])
 model.global_transform=Transform3D(world_basis,joint.to_global(anchor)-world_basis*data[1])
 contacts.append([model,data[1],joint,anchor])
 return model

func add_items():
 contacts.clear()
 var primary=FILES[mode_index] if mode_index<3 or mode_index>=6 else FILES[0]
 var item=mount(primary,right,Vector3.UP*PALM,orientation(primary))
 if not ranged and PROFILES[FILES[mode_index]].size()==4:
  var support=PROFILES[primary][3]
  contacts.append([item,support,left,Vector3.UP*PALM])
  if not armor_on:sphere(item,support,.025,Color("6ba8e9"))
 elif primary in ["dagger","dagger002"]:
  mount("dagger002" if primary=="dagger" else "dagger",left,Vector3.UP*PALM,Basis(Vector3.UP,-.22)*orientation("dagger002" if primary=="dagger" else "dagger"))
 elif mode_index in [3,4,5]:
  var forearm=socket("lowerarm_l")
  var id=FILES[mode_index]
  var point=bone_p("lowerarm_l").lerp(bone_p("hand_l"),.62)+Vector3(.048,0,.056)
  mount(id,forearm,forearm.to_local(point),Basis(Vector3.UP,.68)*Basis(Vector3.BACK,deg_to_rad(PROFILES[id][2])))

var cpu_cut=DisplayServer.get_name()=="headless" or "--cpu-cut" in OS.get_cmdline_user_args()
var layer_fit
var layer_cache={}
var cloth_on=true
var cloth_cache={}
var cloth:MeshInstance3D
func dress_lab():
 if not cloth_on:return
 var key=model_index*2+int(armor_on)
 if not cloth_cache.has(key) and not cpu_cut and prepared.has("cloth%d"%key):
  var mesh=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,prepared["cloth%d"%key])
  mesh.surface_set_material(0,preload("res://Cloth.gd").fabric_material())
  cloth_cache[key]=mesh
 if not cloth_cache.has(key):cloth_cache[key]=preload("res://Cloth.gd").build(rig,armor_on)
 cloth=MeshInstance3D.new()
 rig.add_child(cloth)
 cloth.mesh=cloth_cache[key]
 cloth.skin=rig.create_skin_from_rest_transforms()
 cloth.skeleton=NodePath("..")

var armor_on=true
var worn=[]
var armor_cache={}
func wear(id:String,bone:String,center:Vector3,size:Vector3,axes:Basis=Basis.IDENTITY):
 var holder=socket(bone)
 if not armor_cache.has(id):armor_cache[id]=load("res://assets/armor/"+id+".glb")
 var part=armor_cache[id].instantiate()
 holder.add_child(part)
 var bounds=AABB()
 for mesh in part.find_children("*","MeshInstance3D",true,false):
  var box=(part.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
  bounds=box if not bounds.has_volume() else bounds.merge(box)
 if not bounds.has_volume():
  push_error("Empty armor: "+id)
  return
 var basis=axes*Basis.from_scale(size/bounds.size)
 part.global_transform=Transform3D(basis,center-basis*bounds.get_center())
 worn.append([part,bounds.get_center(),holder,holder.to_local(center),bone,basis.get_scale(),holder.global_basis.inverse()*axes])

func fit_armor():
 worn.clear()
 if not armor_on:return
 var waist=bone_p("pelvis")
 var neck=bone_p("neck_01")
 var width=bone_p("upperarm_l").distance_to(bone_p("upperarm_r"))
 var chest_width=clampf(width+.075,.40,.49)
 wear("helm","Head",bone_p("Head")+Vector3.UP*.075,Vector3(.34,.32,.28))
 wear("chest","spine_03",waist.lerp(neck,.49),Vector3(chest_width,(neck.y-waist.y)*1.17,.35))
 wear("belt","pelvis",waist-Vector3.UP*.032,Vector3(.43,.235,.355))
 for side in ["l","r"]:
  var foot=bone_p("foot_"+side)
  var knee=bone_p("calf_"+side)
  var hip=bone_p("thigh_"+side)
  var palm=bone_p("hand_"+side)
  var elbow=bone_p("lowerarm_"+side)
  var down=Vector3.DOWN
  wear("thigh_"+side,"thigh_"+side,hip.lerp(knee,.5),Vector3(.188,hip.distance_to(knee)-.022,.212),Basis(Quaternion(down,hip.direction_to(knee))))
  wear("shin_"+side,"calf_"+side,knee.lerp(foot,.5),Vector3(.17,knee.distance_to(foot)-.018,.19),Basis(Quaternion(down,knee.direction_to(foot))))
  wear("boot_"+side,"foot_"+side,Vector3(foot.x,.073,foot.z+.062),Vector3(.156,.146,.31))
  var axis=elbow.direction_to(palm)
  wear("glove_"+side,"hand_"+side,palm+Vector3.BACK*PALM-axis*.061,Vector3(.115,.258,.115),Basis(Quaternion(down,axis)))

func setup_stage():
 camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=3.12
 add_child(camera)
 camera.position=Vector3(2.4,1.55,3.8)
 camera.look_at(Vector3(0.,1.16,0.))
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
 floor_mesh=MeshInstance3D.new()
 var m=PlaneMesh.new()
 m.size=Vector2(12.,12.)
 floor_mesh.mesh=m
 floor_mesh.material_override=material(Color("263847"))
 add_child(floor_mesh)
 add_child(stairs)
 var overlay=CanvasLayer.new()
 add_child(overlay)
 title=Label.new()
 title.position=Vector2(25,18)
 title.add_theme_font_size_override("font_size",19)
 title.add_theme_constant_override("outline_size",5)
 overlay.add_child(title)
var clips=JSON.parse_string(FileAccess.get_file_as_string("res://fixtures/UAL.json"))
var clock_time=0.
var paused=false
var testing="--self-test" in OS.get_cmdline_user_args()
var tracks=[]
var duration=0.
var head_marker:Node3D
var samples=0
var grip_basis:Basis
var segments=[]

func lower_track(row):
 var bone:String=row[0]
 return bone=="pelvis" or bone.begins_with("thigh_") or bone.begins_with("calf_") or bone.begins_with("foot_") or bone.begins_with("ball_")

func prepare_clip():
 var key=6+model_index if ranged else model_index*3+pose_index
 if clip_cache.has(key):
  tracks=clip_cache[key][0]
  duration=clip_cache[key][1]
  clock_time=0.
  apply_clip(0.)
  return
 tracks=[]
 duration=0.
 clock_time=0.
 if ranged and ranged_keys.is_empty():
  ranged_keys=JSON.parse_string(FileAccess.get_file_as_string("res://fixtures/Ranged.json"))
 var hip_rotation=[]
 var source_tracks=ranged_keys if ranged else clips[REPORT_POSES[pose_index]]
 var base_count=source_tracks.size()
 if ranged:
  source_tracks=source_tracks.duplicate()
  for row in clips["Walk_Loop"]:
   if not lower_track(row):continue
   # Two complete strides per shot keep the seam continuous.
   var times=[]
   var values=[]
   for cycle in 2:
    for idx in row[2].size():
     var stamp=(cycle+row[2][idx]/(4./3.))*1.45
     if times and stamp-times[-1]<.00001:continue
     times.append(stamp)
     values.append(row[3][idx])
   source_tracks.append([row[0],row[1],times,values])
   if row[0]=="pelvis" and row[1].size()==4:hip_rotation=source_tracks[-1]
 for idx in source_tracks.size():
  var data=source_tracks[idx]
  var i=rig.find_bone(data[0])
  if i<0:continue
  var times=PackedFloat32Array(data[2])
  duration=maxf(duration,times[-1])
  var keys=[]
  for k in data[3]:
   if k.size()==4:
    var r=data[1]
    var rest_q=Quaternion(r[0],r[1],r[2],r[3]).normalized()
    var q=Quaternion(k[0],k[1],k[2],k[3]).normalized()
    var target=rig.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion()
    keys.append((target*rest_q.inverse()*q).normalized())
   else:keys.append(rig.get_bone_rest(i).origin+scalar(k,0)-scalar(data[1],0))
  tracks.append([i,times,keys,is_same(data,hip_rotation),idx>=base_count])
 clip_cache[key]=[tracks,duration]
 apply_clip(0.)

func update_layers():
 var hip=bone_p("pelvis")
 var neck=bone_p("neck_01")
 var up=hip.direction_to(neck)
 var lateral=bone_p("upperarm_r").direction_to(bone_p("upperarm_l"))
 var front=lateral.cross(up).normalized()
 var frame=Basis(up.cross(front),up,front)
 for piece in worn:
  var id=piece[4]
  var holder=piece[2]
  var part=piece[0]
  var center:Vector3
  var axes=frame
  if id=="spine_03":
   center=hip.lerp(neck,.49)
  elif id=="Head":
   center=bone_p(id)+neck.direction_to(bone_p(id))*.075
   axes=holder.global_basis*piece[6]
  elif id.begins_with("hand_"):
   var side=id.right(1)
   var wrist=bone_p(id)
   var axis=bone_p("lowerarm_"+side).direction_to(wrist)
   var palm=holder.to_global(Vector3.UP*PALM)
   # Keep the proximal opening on the forearm during wrist rotation.
   var opening=wrist-axis*.106
   axis=opening.direction_to(palm)
   center=palm-axis*.078
   axes=Basis(Quaternion(Vector3.DOWN,axis))
  elif id.begins_with("thigh_") or id.begins_with("calf_"):
   var end=bone_p(("calf_" if id.begins_with("thigh_") else "foot_")+id.right(1))
   var direction=bone_p(id).direction_to(end)
   center=bone_p(id).lerp(end,.5)
   var across=front.cross(direction).normalized()
   axes=Basis(across,-direction,across.cross(-direction))
  else:continue
  var basis=axes*Basis.from_scale(piece[5])
  part.global_transform=Transform3D(basis,center-basis*piece[1])
  piece[3]=holder.to_local(center)

func apply_clip(time:float):
 var weight=smoothstep(0.,1.,gait)
 for track in tracks:
  if track[4] and weight==0.:continue
  var times:PackedFloat32Array=track[1]
  var b=mini(times.bsearch(time),times.size()-1)
  var a=maxi(0,b-1)
  var t=0. if a==b else clampf(inverse_lerp(times[a],times[b],time),0.,1.)
  var keys=track[2]
  if track[3]:
   var spine=rig.find_bone("spine_01")
   var aim=rig.get_bone_pose_rotation(track[0])*rig.get_bone_pose_rotation(spine)
   var hip=rig.get_bone_pose_rotation(track[0]).slerp(keys[a].slerp(keys[b],t),weight)
   rig.set_bone_pose_rotation(track[0],hip)
   rig.set_bone_pose_rotation(spine,hip.inverse()*aim)
  elif keys[0] is Quaternion:
   var q=keys[a].slerp(keys[b],t)
   if track[4]:q=rig.get_bone_pose_rotation(track[0]).slerp(q,weight)
   rig.set_bone_pose_rotation(track[0],q)
  else:
   var pos=keys[a].lerp(keys[b],t)
   if track[4]:pos=rig.get_bone_pose_position(track[0]).lerp(pos,weight)
   rig.set_bone_pose_position(track[0],pos)
 rig.force_update_all_bone_transforms()
 if not ranged and PROFILES[FILES[mode_index]].size()==4 and contacts.size()==2:
  var hit=contacts[0]
  var primary=bone_p("hand_r")+rig.get_bone_global_pose(rig.find_bone("hand_r")).basis.y*PALM
  var rot=rig.get_bone_global_pose(rig.find_bone("hand_r")).basis*grip_basis
  var axis=rot.y.normalized()
  var safe=Vector3(axis.x,maxf(axis.y,-.32),axis.z).normalized()
  if axis.y<-.32:
   safe=Vector3(axis.x,0,axis.z).normalized()*.95+Vector3.DOWN*.31
   rot=Basis(Quaternion(axis,safe.normalized()))*rot
  var offset=rot*(contacts[1][1]-hit[1])
  var body=bone_p("spine_03")
  var across=bone_p("upperarm_r").direction_to(bone_p("upperarm_l"))
  var facing=across.cross(bone_p("pelvis").direction_to(bone_p("neck_01"))).normalized()
  primary+=facing*maxf(0.,.29-(primary-body).dot(facing))
  var lateral=(primary+offset*.5-body).dot(across)
  primary-=across*(lateral-clampf(lateral,-.095,.095))
  primary+=facing*maxf(0.,.26-(primary+offset-body).dot(facing))
  var up=bone_p("pelvis").direction_to(bone_p("neck_01"))
  var shoulders=bone_p("upperarm_l").lerp(bone_p("upperarm_r"),.5)
  var middle=primary+offset*.5-shoulders
  primary+=up*maxf(0.,-.235-middle.dot(up))
  primary+=facing*maxf(0.,.39-middle.dot(facing))
  var wrist=primary-facing*PALM
  for loop in 5:
   for side in ["r","l"]:
    var center=bone_p("upperarm_"+side)
    var mid=bone_p("lowerarm_"+side)
    var radius=center.distance_to(mid)+mid.distance_to(bone_p("hand_"+side))-.008
    if side=="l":center-=offset
    wrist=center+(wrist-center).limit_length(radius)
  var palm=wrist+facing*PALM
  arm("r",palm,facing)
  var current=rig.get_bone_global_pose(rig.find_bone("hand_r")).basis
  hit[0].basis=current.inverse()*rot
  hit[0].position=Vector3.UP*PALM-hit[0].basis*hit[1]
  arm("l",palm+offset,facing)
 if ranged:plant_feet(time,weight)
 if ranged:
  right.transform=rig.get_bone_global_pose(right.bone_idx)
  shot.guide(self,time)
 for side in ["_l","_r"]:
  var lower=rig.find_bone("lowerarm"+side)
  var neutral=rig.get_bone_rest(lower).basis.orthonormalized().get_rotation_quaternion()
  for k in range(1,4):
   rig.set_bone_pose_rotation(rig.find_bone("sleeve%d%s"%[k,side]),neutral.slerp(rig.get_bone_pose_rotation(lower),k*.25))
 rig.force_update_all_bone_transforms()
 for attachment in rig.get_children():
  if attachment is BoneAttachment3D:attachment.transform=rig.get_bone_global_pose(attachment.bone_idx)
 if ranged:shot.sample(time,left)
 update_layers()
 if layer_fit:
  if cpu_cut:cloth.mesh=layer_fit.pose(rig,layer_cache)
  else:layer_fit.update_display()
 for part in segments:
  var x=bone_p(part[1])
  var y=bone_p(part[2])
  part[0].global_transform=Transform3D(Basis(Quaternion(Vector3.UP,(y-x).normalized())),(x+y)*.5)
 if is_instance_valid(head_marker):head_marker.position=bone_p("Head")+Vector3.UP*.075

func _process(dt):
 if testing or paused or duration<=0:return
 advance(dt)

func advance(dt):
 if ranged:
  var release_dt=fposmod(shot.RELEASE-clock_time,duration)
  if release_dt>0. and release_dt<dt:
   # Sample the rail at release even when a render frame straddles the shot.
   gait=move_toward(gait,float(walking),release_dt/BLEND_SECONDS)
   apply_clip(shot.RELEASE)
   clock_time=shot.RELEASE
   dt-=release_dt
  gait=move_toward(gait,float(walking),dt/BLEND_SECONDS)
 clock_time=fmod(clock_time+dt,duration)
 apply_clip(clock_time if ranged else floor(clock_time*30.)/30.)

func self_test():
 armor_on=true
 var fails=0
 var count=0
 var worst=0.
 for b in 2:
  for pose in 3:
   for equip in FILES.size():
    model_index=b
    pose_index=pose
    mode_index=equip
    armor_on=not "--cloth" in OS.get_cmdline_user_args()
    rebuild()
    await get_tree().process_frame
    var ok=contacts.size()==(1 if equip in [0,6,7,8,9] else 2)
    ok=ok and worn.size()==(11 if armor_on else 0) and cloth.mesh.get_surface_count()==1 and cloth.skin.get_bind_count()==rig.get_bone_count()
    var before=bone_p("hand_r")
    var moved=false
    for frame in 13:
     apply_clip(duration*frame/12.)
     samples+=1
     moved=moved or before.distance_to(bone_p("hand_r"))>.001
     for piece in worn:
      var actual=piece[0].to_global(piece[1])
      var intended=piece[2].to_global(piece[3])
      var joint=bone_p(piece[4])
      var reach=.36 if piece[4].begins_with("spine") else .29
      ok=ok and actual.distance_to(joint)<reach
      ok=ok and actual.is_finite() and actual.distance_to(intended)<.002 and piece[2].bone_name==piece[4]
     for check in contacts:
      var err=check[0].to_global(check[1]).distance_to(check[2].to_global(check[3]))
      worst=maxf(worst,err)
      ok=ok and err<.002 and check[0].is_inside_tree() and check[2].bone_idx>=0
    ok=ok and moved
    if ok:count+=1
    else:
     print("FAIL ",b," ",pose," ",equip," ",worst)
     fails+=1
    if "--shots" in OS.get_cmdline_user_args() and equip==10:
     apply_clip(duration*.42)
     await get_tree().process_frame
     await RenderingServer.frame_post_draw
     get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://.godot/%s%d_%d.png"%["animated" if armor_on else "base",b,pose]))
 print("GRIP_FIXTURE_OK=",count," FAIL=",fails," max_mm=",worst*1000," frames=",samples)
 get_tree().quit(fails)

# In-place gait: 55% support, then a short swing returning to the same footprint.
func plant_feet(time:float,weight:float):
 var targets=[]
 var drop=0.
 for side in ["l","r"]:
  var foot="foot_"+side
  var hip=bone_p("thigh_"+side)
  var knee=bone_p("calf_"+side)
  var ankle=bone_p(foot)
  var rest=rig.get_bone_global_rest(rig.find_bone(foot))
  var goal=rest.origin
  var phase=fposmod(time/1.45+(.5 if side=="r" else 0.),1.)
  var u=clampf((phase-.50)/.45,0.,1.)
  var swing=weight*pow(sin(PI*u),2.)
  goal.y+=swing*.145
  goal.z+=swing*(ankle.z-goal.z)*.74
  var rotation=floor_mesh.basis
  if terrain>=3:
   # The mesh centre is 62 mm ahead of the ankle. Keep the whole sole
   # on its tread, including the rearward movement during lift.
   var tread=stairs.get_child(3 if side=="l" else 2)
   goal.z=tread.position.z-.062+clampf(goal.z-rest.origin.z,-.032,.032)
   goal.y+=tread.position.y+tread.mesh.size.y*.5
  elif terrain!=0:
   goal=rotation*goal
  var a=hip.distance_to(knee)
  var b=knee.distance_to(ankle)
  var offset=hip-goal
  var height=sqrt(maxf(0.,pow(a+b-.003,2.)-offset.x*offset.x-offset.z*offset.z))
  drop=maxf(drop,offset.y-height)
  targets.append([side,goal,rotation*rest.basis,a,b])
 if drop>0.:
  var pelvis=rig.find_bone("pelvis")
  var parent=rig.get_bone_global_pose(rig.get_bone_parent(pelvis)).basis
  rig.set_bone_pose_position(pelvis,rig.get_bone_pose_position(pelvis)-parent.inverse()*Vector3.UP*drop)
  rig.force_update_all_bone_transforms()
 for entry in targets:
  var side=entry[0]
  var goal=entry[1]
  var a=entry[3]
  var b=entry[4]
  var hip=bone_p("thigh_"+side)
  var axis=hip.direction_to(goal)
  var d=hip.distance_to(goal)
  var along=(a*a+d*d-b*b)/(2.*d)
  var pole=Vector3.BACK.slide(axis).normalized()
  var knee=hip+axis*along+pole*sqrt(maxf(0.,a*a-along*along))
  for pair in [["thigh_"+side,"calf_"+side,knee],["calf_"+side,"foot_"+side,goal]]:
   var start=bone_p(pair[0])
   var from_dir=start.direction_to(bone_p(pair[1]))
   var target=start.direction_to(pair[2])
   var cross=from_dir.cross(target)
   var delta=Basis.IDENTITY
   if cross.length_squared()>1e-14:
    delta=Basis(cross.normalized(),atan2(cross.length(),from_dir.dot(target)))
   var id=rig.find_bone(pair[0])
   set_world_rotation(id,delta*rig.get_bone_global_pose(id).basis)
  set_world_rotation(rig.find_bone("foot_"+side),entry[2])

func set_world_rotation(id:int,world:Basis):
 var parent=rig.get_bone_global_pose(rig.get_bone_parent(id)).basis
 rig.set_bone_pose_rotation(id,(parent.inverse()*world).orthonormalized().get_rotation_quaternion())
 rig.force_update_all_bone_transforms()

const SURFACES=["Пол","Подъём 15°","Спуск 15°","Ступени вверх","Ступени вниз"]
var camera:Camera3D
var terrain=0
var floor_mesh:MeshInstance3D
var stairs=Node3D.new()

func set_ground(index:int):
 terrain=index
 camera.position=Vector3(2.4,1.55,3.8) if index==0 else Vector3(4.,2.8,1.25)
 camera.look_at(Vector3(0.,1.16 if index==0 else .94,0.))
 floor_mesh.visible=index<3
 floor_mesh.rotation.x=deg_to_rad(-15. if index==1 else (15. if index==2 else 0.))
 stairs.visible=index>=3
 if not stairs.visible:return
 if stairs.get_child_count()==0:
  for i in 6:
   var step=MeshInstance3D.new()
   step.mesh=BoxMesh.new()
   step.mesh.size=Vector3(2.4,.85,.4)
   step.material_override=material(Color("354b60") if i%2 else Color("263847"))
   stairs.add_child(step)
 for i in 6:
  var offset=i-2.5
  stairs.get_child(i).position=Vector3(0,offset*(.14 if index==3 else -.14)-.425,offset*.4)
