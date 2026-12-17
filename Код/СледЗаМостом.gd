extends RefCounted

const SAVE_KEY=&"act_two_story"
const VERSION=1
const CLUE=&"bridge_cargo_inspected"
const TRACK_CLUE=&"river_boot_tracks_seen"
const TORVEN_REPORTED="river_torven_reported"
const TORVEN_CARGO=1
const TORVEN_TRACKS=2
const TORVEN_WAGONER=4
const TRACK_POINT=Vector2(174.42,-131.98)
const TRACK_MARK=preload("res://Код/ОтпечатокСапога.gdshader")
const CART=Vector2(192.,-126.)
const LOOK_FROM=Vector2(189.65,-125.)
const WAGON_PATH="res://Ресурсы игры/MegaKit/Prop_Wagon.gltf"
const RUT=preload("res://Код/КолеяТелеги.gdshader")

var world
var wagoner=preload("res://Код/ВозчикУМоста.gd").new()
var state:Dictionary={}
var cart:Node3D
var bootprints:Node3D
var notice_target=StringName()
var notice=""
var notice_until=0

func setup(context)->void:
 world=context
 var stored:Variant=world.get_tree().get_meta(SAVE_KEY,{})
 state=stored.duplicate(true) if stored is Dictionary else {}
 if world.crypt or world.story.stage()!="ACT_I_DONE" or not ResourceLoader.exists(WAGON_PATH):return
 if "--test-ui" in OS.get_cmdline_user_args() and "--act-two-cart-baseline" in OS.get_cmdline_user_args():return
 var scene=load(WAGON_PATH) as PackedScene
 if not scene:return
 cart=Node3D.new()
 cart.name="ТелегаЗаСтарымМостом"
 world.add_child(cart)
 cart.position=Vector3(CART.x,world.terrain.ground_y(CART.x,CART.y),CART.y)
 cart.rotation.y=2.58+PI
 var model=scene.instantiate()
 cart.add_child(model)
 cargo()
 # The shafts are above the ground; the wheels and bed occupy the collision area.
 var body=StaticBody3D.new()
 cart.add_child(body)
 body.position=Vector3(0.,.55,-1.34)
 var collision=CollisionShape3D.new()
 var shape=BoxShape3D.new()
 shape.size=Vector3(1.95,1.1,1.8)
 collision.shape=shape
 body.add_child(collision)
 var anchor=Vector2(body.global_position.x,body.global_position.z)
 world.obstacles.append(Rect2(anchor-Vector2(1.63,1.58),Vector2(3.26,3.16)))
 trails()
 if not ("--test-ui" in OS.get_cmdline_user_args() and "--act-two-tracks-baseline" in OS.get_cmdline_user_args()):
  tracks()
 if not ("--test-ui" in OS.get_cmdline_user_args() and "--act-two-wagoner-baseline" in OS.get_cmdline_user_args()):
  wagoner.setup(world)

func cargo()->void:
 # Original geometry: iron bars are visibly stacked in the wagon, not a clickable empty bed.
 var cloth=StandardMaterial3D.new()
 cloth.albedo_color=Color("645b46")
 cloth.roughness=1.
 cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
 var metals:Array[StandardMaterial3D]=[]
 for color in [Color("626468"),Color("535759"),Color("6b6961")]:
  var mat=StandardMaterial3D.new()
  mat.albedo_color=color
  mat.roughness=.91
  mat.metallic=.23
  metals.append(mat)
 for i in range(8):
  var row=i/4
  var x=float(i%4)*.22-.33
  var part=MeshInstance3D.new()
  var block=BoxMesh.new()
  block.size=Vector3(.205,.154,.82-float(i%3)*.035)
  part.mesh=block
  part.material_override=metals[i%3]
  part.position=Vector3(x+.035*row,.80+.152*row,-1.36-.045*float(i%3))
  part.rotation.y=sin(float(i))* .041
  cart.add_child(part)
 var tool=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var width=6
 var rows=4
 for j in range(rows-1):
  for i in range(width-1):
   for c in [Vector2i.ZERO,Vector2i.DOWN,Vector2i.ONE,Vector2i.ZERO,Vector2i.ONE,Vector2i.RIGHT]:
    var x=float(i+c.x)/float(width-1)
    var z=float(j+c.y)/float(rows-1)
    var edge=sin(PI*x)
    var drop=sin(PI*z)*.027
    var tuck=.038*sin(x*18.+z*8.)
    tool.add_vertex(Vector3(lerpf(-.61,.62,x)+tuck,.08+lerpf(.72,.975,smoothstep(0.,.42,edge))+.019*cos(x*14.+z*5.)+drop,lerpf(-1.91,-1.30,z)+sin(x*14.)*.033*z))
 tool.generate_normals()
 var tarp=MeshInstance3D.new()
 tarp.mesh=tool.commit()
 tarp.material_override=cloth
 cart.add_child(tarp)

func trails()->void:
 # Both subtle ruts curve from the road edge and fade out, instead of laying a new road over it.
 var curve=Curve2D.new()
 curve.add_point(Vector2(189.51,-118.99),Vector2.ZERO,Vector2(.23,-.81))
 curve.add_point(Vector2(190.15,-122.30),Vector2(-.37,.67),Vector2(.37,-.67))
 curve.add_point(Vector2(192.67,-127.00),Vector2(-.33,.55),Vector2.ZERO)
 curve.bake_interval=.13
 var path=curve.get_baked_points()
 var mat=ShaderMaterial.new()
 mat.shader=RUT
 mat.set_shader_parameter("soil",preload("res://Ресурсы игры/dirt_floor_diff_1k.jpg"))
 for side:float in [-.74,.74]:
  var strip=SurfaceTool.new()
  strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
  for i in path.size():
   var dir=path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]
   var normal=Vector2(-dir.y,dir.x).normalized()
   var center=path[i]+normal*side
   for edge in [0.,1.]:
    var point=center+normal*(edge-.5)*.24
    strip.set_normal(Vector3.UP)
    strip.set_uv(Vector2(edge,float(i)/float(path.size()-1)))
    strip.set_uv2(point*.48)
    strip.add_vertex(Vector3(point.x,world.terrain.terrain_surface_y(point.x,point.y)+.018,point.y))
  var marks=MeshInstance3D.new()
  marks.mesh=strip.commit()
  marks.material_override=mat
  marks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  world.add_child(marks)
  marks.name="КолеяЗаМостом%d"%int(side+1.)

func near()->bool:
 if not is_instance_valid(cart) or world.crypt or not world.hero.is_on_floor():return false
 var here=Vector2(world.hero.position.x,world.hero.position.z)
 return here.distance_to(LOOK_FROM)<=1.62 and here.distance_to(CART)<=3.4 and world.clear_segment(here,LOOK_FROM)

func tracks()->void:
 bootprints=Node3D.new()
 bootprints.name="СледыУБереговыхКамней"
 world.add_child(bootprints)
 # This is one broken 3.5 m patch from the wagon side toward the river, not a path.
 var patch=[Vector2(176.03,-131.22),Vector2(175.26,-131.83),Vector2(174.67,-131.77),Vector2(173.97,-132.22),Vector2(173.31,-132.16),Vector2(172.77,-132.64)]
 var texture=preload("res://Ресурсы игры/dirt_floor_diff_1k.jpg")
 const GRID=4
 var tool=SurfaceTool.new()
 for id in patch.size():
  var at:Vector2=patch[id]
  var heading=Vector2(-1.,-.28).rotated(sin(float(id)*4.7)*.14).normalized()
  var across=Vector2(heading.y,-heading.x)
  var mat=ShaderMaterial.new()
  mat.shader=TRACK_MARK
  mat.set_shader_parameter("soil",texture)
  mat.set_shader_parameter("worn",[.52,.17,.41,.13,.61,.72][id])
  tool.begin(Mesh.PRIMITIVE_TRIANGLES)
  for z in GRID:
   for x in GRID:
    for c in [Vector2i.ZERO,Vector2i.DOWN,Vector2i.ONE,Vector2i.ZERO,Vector2i.ONE,Vector2i.RIGHT]:
     var uv=Vector2(float(x+c.x)/GRID,float(z+c.y)/GRID)
     var pt=at+across*(uv.x-.5)*.37+heading*(.5-uv.y)*.54
     tool.set_normal(Vector3.UP)
     tool.set_uv(Vector2(uv.x if id%2==0 else 1.-uv.x,uv.y))
     tool.set_uv2(pt*.48)
     tool.add_vertex(Vector3(pt.x,world.terrain.terrain_surface_y(pt.x,pt.y)+.018,pt.y))
  var mark=MeshInstance3D.new()
  mark.name="СледСапога%d"%id
  mark.mesh=tool.commit()
  mark.material_override=mat
  mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  bootprints.add_child(mark)

func near_tracks()->bool:
 if not is_instance_valid(bootprints) or world.crypt or not world.hero.is_on_floor():return false
 var here=Vector2(world.hero.position.x,world.hero.position.z)
 return here.distance_to(TRACK_POINT)<=2.62 and world.clear_segment(here,TRACK_POINT)

func current_target()->StringName:
 if near_tracks():return TRACK_CLUE
 if near():return CLUE
 return &""

func result_text(target:StringName)->String:
 return "Следы пошли к реке" if target==TRACK_CLUE else "Груз на месте"

func prompt(key:String)->String:
 var target=current_target()
 if target.is_empty():return wagoner.prompt(key)
 if target==notice_target and Time.get_ticks_msec()<notice_until:return notice
 if bool(state.get(String(target),false)):return result_text(target)
 return "%s · Осмотреть следы"%key if target==TRACK_CLUE else "%s · Осмотреть телегу"%key

func interact()->bool:
 if not world.panel.mode.is_empty():return false
 var target=current_target()
 if target.is_empty():return wagoner.interact()
 if bool(state.get(String(target),false)):return true
 if int(state.get("version",0))>VERSION:return true
 notice=result_text(target) if record_fact(target) else "Не удалось сохранить находку"
 notice_target=target
 notice_until=Time.get_ticks_msec()+3200
 return true

func record_fact(target:StringName)->bool:
 if not target in [CLUE,TRACK_CLUE,&"river_wagoner_heard"]:return false
 if bool(state.get(String(target),false)):return true
 if int(state.get("version",0))>VERSION:return false
 var old=state
 var next=state.duplicate(true)
 next["version"]=VERSION
 next[String(target)]=true
 state=next
 if not world.save_session():
  state=old
  return false
 world.get_tree().set_meta(SAVE_KEY,next.duplicate(true))
 return true


func torven_pending()->int:
 if world.crypt or world.story.stage()!="ACT_I_DONE" or int(state.get("version",0))>VERSION:return 0
 if "--test-ui" in OS.get_cmdline_user_args() and "--act-two-torven-baseline" in OS.get_cmdline_user_args():return 0
 var known=0
 if bool(state.get(String(CLUE),false)):known|=TORVEN_CARGO
 if bool(state.get(String(TRACK_CLUE),false)):known|=TORVEN_TRACKS
 if bool(state.get("river_wagoner_heard",false)):known|=TORVEN_WAGONER
 var reported=int(state.get(TORVEN_REPORTED,0))&7
 return known&(~reported)

func report_torven_river(line:Label,button:Button)->void:
 if world.villagers.speaking!="N02" or world.panel.mode!="npc":return
 var facts=torven_pending()
 if facts==0:return
 var old=state
 var next=state.duplicate(true)
 next["version"]=VERSION
 next[TORVEN_REPORTED]=(int(state.get(TORVEN_REPORTED,0))&7)|facts
 state=next
 if not world.save_session():
  state=old
  line.text="Не удалось сохранить доклад. Попробуй ещё раз."
  return
 world.get_tree().set_meta(SAVE_KEY,next.duplicate(true))
 var lines:Array[String]=[]
 if facts&TORVEN_CARGO:lines.append("Груз на месте.")
 if facts&TORVEN_TRACKS:lines.append("Следы идут к реке.")
 if facts&TORVEN_WAGONER:lines.append("Возчик жив.")
 var answer="К реке… Ладно. Не станем гадать, чьи они."
 if facts&TORVEN_CARGO:answer="Железо цело. Уже легче."
 if facts&TORVEN_WAGONER:answer="Жив? Хорошо. Про железо потом поговорим."
 line.text="Ты: %s\nТорвен: %s"%[" ".join(lines),answer]
 button.hide()
