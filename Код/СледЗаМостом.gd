extends RefCounted

const SAVE_KEY=&"act_two_story"
const VERSION=1
const CLUE=&"bridge_cargo_inspected"
const CART=Vector2(192.,-126.)
const LOOK_FROM=Vector2(189.65,-125.)
const WAGON_PATH="res://Ресурсы игры/MegaKit/Prop_Wagon.gltf"
const RUT=preload("res://Код/КолеяТелеги.gdshader")

var world
var state:Dictionary={}
var cart:Node3D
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

func prompt(key:String)->String:
 if Time.get_ticks_msec()<notice_until:return notice
 if not near():return ""
 return "Груз на месте" if bool(state.get(String(CLUE),false)) else "%s · Осмотреть телегу"%key

func interact()->bool:
 if not world.panel.mode.is_empty() or not near():return false
 if bool(state.get(String(CLUE),false)):return true
 if int(state.get("version",0))>VERSION:return true
 var old=state
 var next=state.duplicate(true)
 next["version"]=VERSION
 next[String(CLUE)]=true
 state=next
 if world.save_session():
  world.get_tree().set_meta(SAVE_KEY,next.duplicate(true))
  notice="Груз на месте"
 else:
  state=old
  notice="Не удалось сохранить находку"
 notice_until=Time.get_ticks_msec()+3200
 return true
