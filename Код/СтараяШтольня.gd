extends RefCounted

# A separate optional dungeon; these coordinates never modify the quest crypt.
const ENTRY:=Vector2(-145.,-239.)
const SURFACE_RETURN:=Vector2(-145.,-235.6)
const FONT=preload("res://Ресурсы игры/Интерфейс/AshValleySerif-Semibold.ttf")
const CRAG=preload("res://Ресурсы игры/nature/rock_largeA.glb")
const STONE=preload("res://Ресурсы игры/rocky_terrain_02_diff_1k.jpg")
const TIMBER=preload("res://Ресурсы игры/MegaKit/T_WoodTrim_BaseColor.png")
const LANTERN=preload("res://Ресурсы игры/graveyard/lantern-glass.glb")
const TORCH=preload("res://Ресурсы игры/Долина/Torch_Metal.gltf")
const STAIRS=preload("res://Сцены/Подземелья/СтупениШтольни.tscn")
const ROUGH_MASONRY=preload("res://Ресурсы игры/cobblestone_floor_01_diff_1k.jpg")
const ARCH=preload("res://Сцены/Подземелья/АркаОтстойника.tscn")
const CRATE=preload("res://Ресурсы игры/Долина/Crate_Wooden.gltf")
const FRAME=preload("res://Ресурсы игры/mini/wood-support.glb")
const GUARD=preload("res://Ресурсы игры/Долина/Male.gltf")
const WOLF=preload("res://Ресурсы игры/Wolf.glb")
const LEVELS={
 1: {"name":"Старая штольня · 1","rooms":[[-4,3,8,7,3],[-2,-4,4,8,3],[-8,-10,16,7,4],[4,-17,4,8,3],[2,-22,13,6,4]],
  "start":Vector3(0,0,6),"from_below":Vector3(10,0,-18),"up":Vector3(0,0,8),"down":Vector3(12,0,-19),
  "enemy":Vector3(3,0,-7),"enemy_name":"Сторож штольни","props":[Vector3(-6,0,-7),Vector3(-4,0,-8),Vector3(12,0,-21)]},
 2: {"name":"Старая штольня · 2","rooms":[[-5,4,10,7,3],[-2,-2,4,7,3],[-10,-9,20,8,4],[-14,-8,5,4,3],[-15,-16,8,9,4],[7,-14,5,7,3],[7,-18,8,6,4]],
  "start":Vector3(0,0,7),"up":Vector3(0,0,9),"down":Vector3(12.8,0,-15),"from_below":Vector3(11.25,0,-13.1),"enemy":Vector3(-4,0,-5),"enemy_name":"Волк в глубине","props":[Vector3(-10,0,-13),Vector3(9,0,-15),Vector3(2,0,-7)]},
 3: {"name":"Старая штольня · 3","rooms":[[-4,3,8,7,3],[-2,-4,4,8,3],[-4,-3,3,2,3],[-8,-4,4,4,3],[-5,-10,10,7,3]],
  "start":Vector3(0,0,6),"up":Vector3(0,0,8),"enemy_name":"Штольневая крыса",
  "props":[Vector3(-3.7,0,-8.6),Vector3(3.55,0,-8.6)],
  "torches":[Vector3(1.45,1.25,3.8),Vector3(-6.9,1.25,-3.3),Vector3(.7,1.25,-9.6)]}
}
var floor_id:int=0
var world:Node3D
var markers:Array[Dictionary]=[]
var cleared:Array=[]
var explored:Dictionary={}
var changing:bool=false
var rock_face:StandardMaterial3D
var rock_cap:StandardMaterial3D
var wood_beam:StandardMaterial3D
var wood_tread:StandardMaterial3D
var iron:StandardMaterial3D
var recess:StandardMaterial3D

func setup(context):
 world=context
 var tree:SceneTree=world.get_tree()
 floor_id=clampi(int(tree.get_meta("mine_floor",world.get_meta("mine_floor",0))),0,LEVELS.size())
 cleared=tree.get_meta("mine_cleared",[]).duplicate()
 explored=tree.get_meta("mine_explored",{}).duplicate(true)

static func scene_path(id:int)->String:
 return "res://Сцены/Подземелья/Штольня_%d.tscn"%id if LEVELS.has(id) else "res://Сцены/Мир.tscn"

func title()->String:
 return LEVELS[floor_id].name if floor_id>0 else "Старая штольня"

func key()->String:
 return "mine_%d"%floor_id

func enemies_name()->String:
 return LEVELS[floor_id].enemy_name

func floorspace()->Array:
 return LEVELS[floor_id].rooms

func add_light(parent:Node3D,p:Vector3,warm:bool):
 var light:=OmniLight3D.new()
 light.position=p
 light.omni_range=6.
 light.omni_attenuation=1.5
 light.light_energy=2.2
 light.light_color=Color("f7ad5d") if warm else Color("94acd2")
 parent.add_child(light)

func textured(texture:Texture2D,color:Color,repeat:float=.65)->StandardMaterial3D:
 var mat:=StandardMaterial3D.new()
 mat.albedo_texture=texture
 mat.albedo_color=color
 mat.roughness=.91
 mat.uv1_triplanar=true
 mat.uv1_world_triplanar=true
 mat.uv1_scale=Vector3.ONE*repeat
 return mat

func texture_model(node:Node3D,texture:Texture2D,color:Color):
 var mat:=textured(texture,color)
 for mesh:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):mesh.material_override=mat

func material_set():
 if rock_face!=null:return
 rock_face=textured(ROUGH_MASONRY,Color("968c80") if floor_id==1 else Color("8c949d"),.74)
 rock_cap=textured(ROUGH_MASONRY,Color("655f56") if floor_id==1 else Color("667078"),.79)
 wood_beam=textured(TIMBER,Color("7c634d"),.78)
 wood_tread=textured(TIMBER,Color("99836a"),.96)
 iron=StandardMaterial3D.new()
 iron.albedo_color=Color("343330")
 iron.roughness=.85
 recess=StandardMaterial3D.new()
 recess.albedo_color=Color("11100f")
 recess.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED

func piece(parent:Node3D,p:Vector3,size:Vector3,mat:Material):
 var mesh:=MeshInstance3D.new()
 var shape:=BoxMesh.new()
 shape.size=size
 mesh.mesh=shape
 mesh.material_override=mat
 mesh.position=p
 parent.add_child(mesh)

func wall_segment(length:float,h:float,roof:bool,braced:bool)->Node3D:
 material_set()
 var section:=Node3D.new()
 piece(section,Vector3(0,h*.5,0),Vector3(length+.015,h,.66),rock_face)
 if roof:
  piece(section,Vector3(0,.14,0),Vector3(length+.01,.28,.69),rock_cap)
  if braced:
   piece(section,Vector3(0,h*.5,.33),Vector3(.18,h,.14),wood_beam)
   piece(section,Vector3(0,h*.5,-.33),Vector3(.18,h,.14),wood_beam)
 else:
  piece(section,Vector3(0,h-.065,0),Vector3(length+.028,.13,.71),wood_beam)
 return section

func hides_floor_tile(tile:Vector2)->bool:
 # Cosmetic hatch only; collision keeps the uncut original floor mesh.
 return (floor_id==1 and Rect2(11.,-21.5,2.,2.).has_point(tile)) or (floor_id==2 and Rect2(11.8,-17.5,2.,2.).has_point(tile))

func add_stair_model(display:Node3D,down:bool):
 material_set()
 var steps:=STAIRS.instantiate()
 display.add_child(steps)
 steps.position=Vector3(0,.02,-.52 if down else -.86)
 if down:steps.scale=Vector3(1.,-1.,1.)
 else:steps.rotation.y=PI
 for mesh:MeshInstance3D in steps.find_children("*","MeshInstance3D",true,false):mesh.material_override=wood_tread
 var side_z:= -1.42 if down else .02
 for side in [-1.,1.]:
  piece(display,Vector3(side*.99,.11,side_z),Vector3(.17,.22,1.98),wood_beam)
  if down:piece(display,Vector3(side*.93,-.62,side_z),Vector3(.16,1.24,2.0),rock_cap)
 if down:
  piece(display,Vector3(0,-1.02,side_z),Vector3(1.86,.13,2.0),recess)
  piece(display,Vector3(0,-.52,side_z-.99),Vector3(1.89,1.03,.15),recess)

func marker(parent:Node3D,p:Vector3,dest:int,surface:bool,caption:String):
 var display:=Node3D.new()
 display.name="ВходШтольни" if surface else "ВыходВверх" if dest<floor_id else "Спуск"
 parent.add_child(display)
 display.position=p
 var model:=FRAME.instantiate()
 display.add_child(model)
 model.scale=Vector3.ONE*(2.7 if surface else 2.15)
 if not surface:
  add_stair_model(display,dest>floor_id)
  model.position.z=-.42 if dest>floor_id else .67
 texture_model(model,TIMBER,Color("968372"))
 if surface:
  for x in [-1,0,1]:
   var rock:=CRAG.instantiate()
   display.add_child(rock)
   # Keep the middle boulder as the rear crown; do not make a plug in the entrance.
   rock.position=Vector3(x*1.59,-.20 if x==0 else -.17,-1.92 if x==0 else -.59)
   rock.rotation.y=.27*float(x)
   rock.scale=Vector3(3.45,6.45 if x==0 else 6.7,3.48)
   texture_model(rock,STONE,Color("6b665b") if x!=0 else Color("4a4b49"))
  material_set()
  # Low timber sills inside the marked footprint; visual only, the original trigger stays put.
  for z:float in [-.24,.14,.53]:
   piece(display,Vector3(0,.046,z),Vector3(1.34,.09,.18),wood_beam)
  world.solid(display,5.2,2.4,parent)
 var lamp:=LANTERN.instantiate() if surface else TORCH.instantiate()
 display.add_child(lamp)
 lamp.position=Vector3(1.05,1.3,1.05) if surface else Vector3(1.04,1.02,.16)
 lamp.scale=Vector3.ONE*.85
 add_light(display,Vector3(0,1.55,1.2),dest!=2)
 var label:=Label3D.new()
 label.text=("↓  " if not surface and dest>floor_id else "↑  " if not surface else "")+caption
 label.font=FONT
 label.font_size=28
 label.outline_size=8
 label.modulate=Color("f0cf96")
 label.outline_modulate=Color("1c1210")
 label.pixel_size=.011
 label.no_depth_test=surface
 if surface:label.visibility_range_end=28.
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 display.add_child(label)
 label.position=Vector3(0,3.05 if surface else 2.68,.3)
 markers.append({"node":display,"point":p,"destination":dest,"name":caption})

func surface(ground:Node3D):
 var p:=Vector3(ENTRY.x,ground.ground_y(ENTRY.x,ENTRY.y),ENTRY.y)
 marker(world,p,1,true,"Старая штольня")

func populate_floor(ground:Node3D):
 var def:Dictionary=LEVELS[floor_id]
 var zone:=Node3D.new()
 zone.name="Штольня"
 ground.add_child(zone)
 marker(zone,def.up,floor_id-1,false,"На поверхность" if floor_id==1 else "Этаж %d · Вверх"%(floor_id-1))
 if def.has("down"):marker(zone,def.down,floor_id+1,false,"Этаж %d · Спуск"%(floor_id+1))
 var torch_points:Array=def.torches if def.has("torches") else [def.start+Vector3(1.4,1.25,-2.),def.enemy+Vector3(2,1.25,1.7),def.props[-1]+Vector3(0,1.25,0)]
 for p in torch_points:
  var torch:=TORCH.instantiate()
  torch.position=p
  zone.add_child(torch)
  add_light(ground,p+Vector3.UP*.4,floor_id==1)
 material_set()
 for p in def.props:
  var post:=Node3D.new()
  zone.add_child(post)
  post.position=p
  piece(post,Vector3(0,1.22,0),Vector3(.43,2.44,.46),wood_beam)
  piece(post,Vector3(0,.12,0),Vector3(.61,.24,.63),rock_cap)
  piece(post,Vector3(0,1.79,0),Vector3(.49,.12,.52),iron)
  piece(post,Vector3(0,2.4,0),Vector3(.67,.14,.67),wood_beam)
  world.solid(post,.8,.8,ground)
 if floor_id==3:
  dress_sump(zone,ground)
  if floor_id not in cleared:add_storage_rat(zone)
 if def.has("enemy") and floor_id not in cleared:
  var mob:=GUARD.instantiate() if floor_id==1 else WOLF.instantiate()
  mob.name="СторожШтольни" if floor_id==1 else "ВолкШтольни"
  zone.add_child(mob)
  mob.position=def.enemy
  if floor_id==2:mob.scale=Vector3.ONE*.34
  mob.set_meta("mine_enemy",floor_id)
  mob.set_meta("home",mob.position)
  mob.set_meta("hp",64. if floor_id==1 else 81.)
  mob.set_meta("max_hp",mob.get_meta("hp"))
  mob.set_meta("timer",0.)
  if floor_id==1:preload("res://Код/Оформление.gd").hair(mob,false)
  var players:=mob.find_children("*","AnimationPlayer",true,false)
  if not players.is_empty():
   if floor_id==2:mob.set_meta("actor",players[0])
   world.play(players[0],"idle")
  world.enemies.append(mob)

# Atrium's native storage-door section, retinted to the mine and fitted to the side chamber.
func dress_sump(zone:Node3D,ground:Node3D):
 var arch:=ARCH.instantiate() as Node3D
 zone.add_child(arch)
 arch.position=Vector3(-3.98,0,-2.)
 for jamb:MeshInstance3D in arch.find_children("*","MeshInstance3D",true,false):
  jamb.material_override=rock_face
  if jamb.position.y<2.:
   var footprint:=Node3D.new()
   zone.add_child(footprint)
   footprint.position=arch.position+jamb.position
   world.solid(footprint,.24,1.,ground)
 for at:Vector3 in [Vector3(-7.3,0,-3.2),Vector3(-7.08,0,-2.36),Vector3(3.49,0,-9.37)]:
  var cargo:=CRATE.instantiate() as Node3D
  zone.add_child(cargo)
  cargo.position=at
  cargo.rotation.y=at.z*.21
  world.solid(cargo,.75,.75,ground)
 # Two empty, dark channels show where water once collected; they are visual insets
 # against the far wall, outside the playable aisle.
 var ledge:=Node3D.new()
 ledge.position=Vector3(0,0,-8.92)
 zone.add_child(ledge)
 piece(ledge,Vector3(0,.15,0),Vector3(5.65,.3,1.44),rock_cap)
 for x in [-1.4,1.4]:
  piece(ledge,Vector3(x,.306,-.04),Vector3(2.42,.012,.86),recess)
 piece(ledge,Vector3(0,.39,0),Vector3(.16,.18,1.40),rock_face)
 world.solid(ledge,5.65,1.44,ground)
 var sign:=Label3D.new()
 sign.text="Сухой отстойник"
 sign.font=FONT
 sign.font_size=28
 sign.outline_size=7
 sign.modulate=Color("dfc59a")
 sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 sign.pixel_size=.011
 ledge.add_child(sign)
 sign.position=Vector3(0,1.07,.48)

func nearest()->Dictionary:
 var best:Dictionary={}
 var distance:=4.3
 for item in markers:
  if not item.node.visible:continue
  var d:float=world.hero.position.distance_to(item.point)
  if d<distance:
   best=item
   distance=d
 return best

func click_use(cursor:Vector2)->bool:
 if changing:return true
 var current:=nearest()
 if current.is_empty():return false
 var point:Vector3=current.point
 if world.cam.is_position_behind(point):return false
 # Restrict the activation to the clickable doorway, including its world-space label.
 var screen:Vector2=world.cam.unproject_position(point+Vector3.UP*1.25)
 if (cursor-screen).length()>60.:return false
 return enter(int(current.destination))

func prompt()->String:
 var item:=nearest()
 return "ЛКМ · "+str(item.name) if not item.is_empty() else ""

func enter(dest:int)->bool:
 if changing or dest<0 or dest>LEVELS.size():return false
 changing=true
 var tree:SceneTree=world.get_tree()
 var source:=floor_id
 tree.set_meta("mine_floor",dest)
 tree.set_meta("mine_explored",explored)
 tree.set_meta("mine_cleared",cleared)
 tree.set_meta("crypt",false)
 tree.set_meta("return",false)
 var start:=Vector3(SURFACE_RETURN.x,0.,SURFACE_RETURN.y)
 if dest>0:start=LEVELS[dest].from_below if source>dest else LEVELS[dest].start
 tree.set_meta("checkpoint",start)
 tree.set_meta("mine_transition",true)
 world.retain_transition()
 tree.change_scene_to_file(scene_path(dest))
 return true

func record_fall(enemy:Node3D):
 var id:=int(enemy.get_meta("mine_enemy",0))
 if id>0 and id not in cleared:cleared.append(id)

# One native game encounter. Only the mesh, texture and clips come from the CC0 model.
func add_storage_rat(zone:Node3D):
 var packed:=preload("res://rat/Rat.glb")
 var mob:=packed.instantiate() as Node3D
 mob.name="ШтольневаяКрыса"
 zone.add_child(mob)
 mob.position=Vector3(-5.90,0,-2.95)
 mob.rotation.y=1.15
 mob.scale=Vector3.ONE*.66
 mob.set_meta("mine_enemy",3)
 mob.set_meta("hp",27.)
 mob.set_meta("max_hp",27.)
 mob.set_meta("storage_rat",true)
 mob.set_meta("rat_warn",0.)
 mob.set_meta("rat_recovery",0.)
 var mat:=StandardMaterial3D.new()
 mat.albedo_texture=preload("res://rat/T_Rat.png")
 mat.albedo_color=Color(0.82,0.77,0.71)
 mat.roughness=.92
 for mesh:MeshInstance3D in mob.find_children("*","MeshInstance3D",true,false):mesh.material_override=mat
 var anim:=mob.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 mob.set_meta("rat_anim",anim)
 anim.play("Idle")
 var warning:=Label3D.new()
 warning.name="ЗнакУкуса"
 warning.text="!"
 warning.modulate=Color("f1ba6d")
 warning.outline_modulate=Color("2b1c12")
 warning.outline_size=9
 warning.font_size=42
 warning.pixel_size=.007
 warning.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 warning.position.y=1.48
 warning.no_depth_test=true
 warning.hide()
 mob.add_child(warning)
 world.enemies.append(mob)

func tick_storage_rat(mob:Node3D,dt:float):
 if not mob.visible:
  if float(mob.get_meta("rat_warn"))>0.:
   mob.set_meta("rat_warn",0.)
   (mob.get_node("ЗнакУкуса") as Label3D).hide()
   (mob.get_meta("rat_anim") as AnimationPlayer).play("Idle")
  return
 var hero_pos:Vector3=world.hero.position
 var delta:=hero_pos-mob.position
 var distance:=Vector2(delta.x,delta.z).length()
 var can_bite:bool=distance<=1.10 and world.clear_segment(Vector2(mob.position.x,mob.position.z),Vector2(hero_pos.x,hero_pos.z))
 var anim:AnimationPlayer=mob.get_meta("rat_anim")
 var warning:=mob.get_node("ЗнакУкуса") as Label3D
 var recovery:=float(mob.get_meta("rat_recovery"))
 var remaining:=float(mob.get_meta("rat_warn"))
 if remaining>0.:
  remaining=maxf(0.,remaining-dt)
  mob.set_meta("rat_warn",remaining)
  if remaining<=0.:
   warning.hide()
   anim.play("Bite")
   anim.seek(.4,true)
   mob.set_meta("rat_recovery",1.3)
   if can_bite:world.take_hit({"physical":7.})
 elif recovery>0.:
  mob.set_meta("rat_recovery",maxf(0.,recovery-dt))
  if recovery<=dt:anim.play("Idle")
 elif can_bite:
  mob.rotation.y=atan2(delta.x,delta.z)
  anim.play("Threat")
  mob.set_meta("rat_warn",.82)
  warning.show()
 if is_instance_valid(world.target) and mob==world.target and world.chase and distance<1.6 and world.clear_segment(Vector2(mob.position.x,mob.position.z),Vector2(hero_pos.x,hero_pos.z)) and not world.ranged_weapon.active():
  world.cast_skill(0,not world.learned_skill(0))
