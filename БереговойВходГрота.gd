extends "res://Код/Мир.gd"
const Coast=preload("res://Код/МорскойБерег.gd")
const ROCK=preload("res://Ресурсы игры/nature/rock_largeA.glb")
const TEX=preload("res://Ресурсы игры/cobblestone_floor_01_diff_1k.jpg")
const FRAME=preload("res://Ресурсы игры/mini/wood-support.glb")
const GROTTO:="res://Сцены/Грот.tscn"
const X:=216.
var gateway:Node3D
var gateway_locked:=false

func _ready():
 if get_tree().get_meta("grotto_active",false):
  # Continue selected the shared World shell. It owns no nodes yet; release its unused objects.
  set_process(false)
  set_physics_process(false)
  set_process_unhandled_input(false)
  for n in [terrain.rivers,terrain.sea,terrain,hero,cam,villagers,hud]:
   if is_instance_valid(n) and not n.is_inside_tree():n.free()
  get_tree().change_scene_to_file.call_deferred(GROTTO)
  return
 super._ready()
 if not crypt:build_door()
 if get_tree().get_meta("grotto_returned",false):
  get_tree().remove_meta("grotto_returned")
  save_session()

func build_door():
 var z:float=Coast.legacy_shoreline(X)-7.
 gateway=Node3D.new()
 add_child(gateway)
 gateway.position=Vector3(X,terrain.ground_y(X,z),z)
 gateway.rotation.y=PI # Face the inland approach, not the water.
 var mat:=StandardMaterial3D.new()
 mat.albedo_texture=TEX
 mat.albedo_color=Color("777b7e")
 mat.uv1_triplanar=true
 mat.uv1_world_triplanar=true
 mat.uv1_scale=Vector3.ONE*.65
 mat.roughness=.93
 for x in [-1,0,1]:
  var rock:=ROCK.instantiate() as Node3D
  gateway.add_child(rock)
  rock.position=Vector3(1.38*x,-.29,-1.08 if x==0 else .03)
  rock.scale=Vector3(3.2,9.2 if x==0 else 6.4,3.8)
  for m:MeshInstance3D in rock.find_children("*","MeshInstance3D",true,false):m.material_override=mat
 var frame:=FRAME.instantiate() as Node3D
 gateway.add_child(frame)
 frame.scale=Vector3.ONE*2.6
 var wood:=StandardMaterial3D.new()
 wood.albedo_texture=preload("res://Ресурсы игры/MegaKit/T_WoodTrim_BaseColor.png")
 wood.albedo_color=Color("957d69")
 wood.roughness=.92
 wood.uv1_triplanar=true
 wood.uv1_world_triplanar=true
 for frame_part:MeshInstance3D in frame.find_children("*","MeshInstance3D",true,false):frame_part.material_override=wood
 solid(gateway,4.7,2.2,self)
 var label:=Label3D.new()
 label.text="Затопленный грот"
 label.font_size=28
 label.outline_size=8
 label.modulate=Color("e9cfaa")
 label.pixel_size=.011
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 label.no_depth_test=true
 label.visibility_range_end=32.
 gateway.add_child(label)
 label.position.y=3.0
 var glow:=OmniLight3D.new()
 glow.light_color=Color("ffc177")
 glow.light_energy=1.6
 glow.omni_range=4.5
 gateway.add_child(glow)
 glow.position=Vector3(1.1,1.3,1.0)

func return_to()->Vector3:
 var z:float=Coast.legacy_shoreline(X)-11.
 return Vector3(X,terrain.ground_y(X,z)+.02,z)

func _unhandled_input(e):
 if not crypt and not gateway_locked and is_instance_valid(gateway) and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and panel.mode=="" and not panel.aim:
  if hero.position.distance_to(gateway.position)<4.35 and cam.unproject_position(gateway.position+Vector3.UP*1.25).distance_to(e.position)<57.:
   gateway_locked=true
   var t:=get_tree()
   retain_transition()
   t.set_meta("grotto_surface_return",return_to())
   t.set_meta("grotto_active",true)
   if t.has_meta("checkpoint"):t.remove_meta("checkpoint")
   t.change_scene_to_file(GROTTO)
   return
 super._unhandled_input(e)

func _physics_process(dt):
 super._physics_process(dt)
 if not gateway_locked and is_instance_valid(gateway) and panel.mode=="" and hero.position.distance_to(gateway.position)<4.35:
  hud.text="ЛКМ · Затопленный грот"

func save_session()->bool:
 if not super.save_session():return false
 var cfg:=ConfigFile.new()
 var filename:="user://test-ui.cfg" if "--test-ui" in OS.get_cmdline_user_args() else "user://options.cfg"
 if cfg.load(filename)!=OK:return false
 cfg.set_value("session","grotto_active",false)
 return cfg.save(filename)==OK
