extends Node3D
## A local spell in solid stone, not a lever or a story gate.
const RADIUS:=1.00
const BACK_OFF:=1.24
const WARNING_TIME:=.85
const DAMAGE:=12.
const FONT=preload("res://Ресурсы игры/Интерфейс/Jost_700Bold.ttf")
enum Phase { QUIET, WARNING, SPENT }
var phase:=Phase.QUIET
var remaining:=0.
var inlay:=StandardMaterial3D.new()
var warning_wash:=StandardMaterial3D.new()
var wash:MeshInstance3D
var label:Label3D

func _ready():
 process_physics_priority=10
 var stone:=StandardMaterial3D.new()
 stone.albedo_color=Color("#41382f")
 stone.roughness=.92
 cylinder("КаменныйДиск",RADIUS,.032,.016,stone)
 inlay.roughness=.69
 inlay.metallic=.26
 inlay.emission_enabled=true
 var ring:=TorusMesh.new()
 ring.inner_radius=.93
 ring.outer_radius=RADIUS
 ring.rings=32
 ring.ring_segments=8
 mount(ring,"КромкаРуны",.045,inlay)
 # Diamond and strokes distinguish the hazard from the round I/II seal stands.
 for i in 4:
  var fissure:=BoxMesh.new()
  fissure.size=Vector3(.58,.018,.052)
  var line:=mount(fissure,"НасечкаРуны%d"%i,.044,inlay)
  var turn:=PI*.5*i
  var offset:=Vector3(.17,0,.17).rotated(Vector3.UP,turn)
  line.position+=offset
  line.rotation.y=-PI*.25+turn
 warning_wash.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 warning_wash.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 wash=cylinder("Жар",.91,.014,.047,warning_wash)
 label=Label3D.new()
 label.font=FONT
 label.text="Руна вспыхнет"
 label.font_size=28
 label.outline_size=7
 label.modulate=Color("#ffce88")
 label.pixel_size=.011
 label.position.y=.95
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 add_child(label)
 appear(Phase.QUIET)

func mount(mesh:Mesh,name_here:String,y:float,mat:Material)->MeshInstance3D:
 var part:=MeshInstance3D.new()
 part.name=name_here
 part.mesh=mesh
 part.material_override=mat
 part.position.y=y
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(part)
 return part

func cylinder(name_here:String,r:float,h:float,y:float,mat:Material)->MeshInstance3D:
 var plate:=CylinderMesh.new()
 plate.top_radius=r
 plate.bottom_radius=r
 plate.height=h
 plate.radial_segments=32
 plate.rings=1
 return mount(plate,name_here,y,mat)

func appear(next:int):
 phase=next
 var warning:=phase==Phase.WARNING
 var spent:=phase==Phase.SPENT
 inlay.albedo_color=Color("#e4a449") if warning else (Color("#74482a") if not spent else Color("#4c3a2c"))
 inlay.emission=Color("#ffad43") if warning else Color("#a45d23")
 inlay.emission_energy_multiplier=.86 if warning else (.30 if not spent else .08)
 wash.visible=warning
 label.visible=warning

func _physics_process(dt:float):
 var world=get_tree().current_scene
 # This node exists only in the first crypt. Stay inert during scene transitions.
 if not is_instance_valid(world) or not world.has_method("crypt_seal_reachable") or not world.crypt or world.mine.floor_id!=0:return
 var actor:CharacterBody3D=world.hero
 if not is_instance_valid(actor) or world.hp<=0.:return
 var distance:=Vector2(actor.position.x-position.x,actor.position.z-position.z).length()
 var near_floor:=absf(actor.position.y-position.y)<.42
 var in_zone:bool=distance<=RADIUS and near_floor and is_visible_in_tree() and world.terrain.sight(position)
 if phase==Phase.WARNING:
  remaining=maxf(0.,remaining-dt)
  warning_wash.albedo_color=Color(1.,.33,.05,lerpf(.13,.41,1.-remaining/WARNING_TIME))
  if remaining<=0.:
   if in_zone:world.take_hit({"fire":DAMAGE})
   appear(Phase.SPENT)
 elif phase==Phase.SPENT:
  if distance>BACK_OFF:appear(Phase.QUIET)
 elif in_zone and actor.is_on_floor():
  remaining=WARNING_TIME
  warning_wash.albedo_color=Color(1.,.33,.05,.13)
  appear(Phase.WARNING)
