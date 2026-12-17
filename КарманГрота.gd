extends "res://Код/Мир.gd"

const ANCHOR:=Vector3(88.,0.,-72.)
const POINT:=Vector3(-5.4,0.,1.4)*1.4
const START:=Vector3(-1.5,0.,-3.5)*1.4
const ENCOUNTER_ID:=&"prototype.wet.grotto_ooze.01"
const DARK_STONE=preload("res://Ресурсы игры/rocky_terrain_02_diff_1k.jpg")
const FLOOR_STONE=preload("res://Ресурсы игры/cobblestone_floor_01_diff_1k.jpg")
const ROCK=preload("res://Ресурсы игры/nature/rock_largeA.glb")
const WATER=preload("res://Код/Река.gdshader")

class PocketTerrain extends Node3D:
 var active:Dictionary={}
 var tiles:Dictionary={}
 var roads:Array=[]
 var rays:PackedFloat32Array=[]
 var crypt:=false
 func update(_q:Vector3):pass
 func index(v:Vector3)->Vector2i:return Vector2i(floori(v.x/100.),floori(v.z/100.))
 func ground_y(_x:float,_z:float)->float:return 0.
 func sight(_q:Vector3)->bool:return true

var ooze:Node3D
var clip:AnimationPlayer
var windup_ring:MeshInstance3D
var rim:StandardMaterial3D
var tell_state="rest"
var timer_local:=0.
var tells:=0
var strikes:=0
var landed:=0
var queued_target:=Vector3.INF
var heading:=Vector3.FORWARD
var deaths:=0
var crawl_motion_tracks:=0
var warnings:Array[String]=[]
var layout:Node3D
var fled:=0
var exits:=0

func location_title()->String:return "Затопленный грот"
func map_area_key()->String:return "test_wet_pocket"

func _ready():
 # The stock menu loads this preview replacement; the production World script stays untouched.
 # The unmounted stock terrain constructed these two streaming helpers but never attached them.
 for part in [terrain.rivers, terrain.sea]:
  if is_instance_valid(part) and part.get_parent()==null:part.free()
 terrain.free()
 terrain=PocketTerrain.new()
 terrain.active[terrain.index(ANCHOR)]=true
 add_child(terrain)
 add_child(villagers)
 villagers.setup(self)
 story.setup(self)
 story.can_record=false
 mine.setup(self)
 class_id=get_tree().get_meta("class_id","knight")
 attrs=Profiles.stats(class_id)
 var chosen=Profiles.start_ids(get_tree().get_meta("starter",[]))
 learned=Profiles.known(class_id) if chosen.is_empty() else chosen.duplicate()
 hp=max_hp()
 mp=max_mp()
 portal=Vector3.INF
 build_pocket()
 add_child(hero)
 var saved:Vector3=get_tree().get_meta("checkpoint",ANCHOR+START)
 hero.position=saved if land_at(saved) else ANCHOR+START
 hero.position.y=.03
 hero.floor_snap_length=.35
 var c:=CollisionShape3D.new()
 var capsule:=CapsuleShape3D.new()
 capsule.height=1.7
 capsule.radius=.34
 c.shape=capsule
 c.position.y=.86
 hero.add_child(c)
 anim=dress(hero,get_tree().get_meta("model","Male"))
 var progress:Array=get_tree().get_meta("progress",[])
 if progress.size()>=13:
  attrs=progress[0].duplicate()
  points=progress[1]
  skill_points=progress[2]
  mastery=progress[3]
  hunger=progress[6]
  fatigue=progress[7]
  learned=progress[8].duplicate()
  xp=progress[9]
  level=progress[10]
  sectors=progress[12].duplicate()
 else:restore_sectors([])
 bag=get_tree().get_meta("bag",bag).duplicate()
 equipment=get_tree().get_meta("equipment",{}).duplicate()
 bottles=get_tree().get_meta("bottles",bottles)
 hp=get_tree().get_meta("hp",max_hp())
 mp=get_tree().get_meta("mp",max_mp())
 set_weapon(progress[11] if progress.size()>=13 else Profiles.START_WEAPONS[Profiles.index(class_id)])
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.size=12.4
 cam.far=55.
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("#12141b")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("#acb9c9")
 env.ambient_light_energy=.42
 cam.environment=env
 add_child(cam)
 cam.current=true
 var layer:=CanvasLayer.new()
 add_child(layer)
 layer.add_child(hud)
 hud.position=Vector2(698,810)
 hud.size=Vector2(525,38)
 hud.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 hud.add_theme_constant_override("outline_size",7)
 panel=preload("res://ПанельГрота.gd").new()
 panel.world=self
 layer.add_child(panel)
 for widget in panel.get_children():
  if widget is Label and widget.text=="Кромная долина":widget.text="Затопленный грот"
 if progress.size()>=13:
  panel.assign=progress[5].duplicate()
  panel.update_slots()
 var saved_file:=ConfigFile.new()
 var filename:="user://test-ui.cfg" if "--test-ui" in OS.get_cmdline_user_args() else "user://options.cfg"
 if bool(get_tree().get_meta("grotto_ooze_fallen",false)) or (saved_file.load(filename)==OK and saved_file.get_value("session","grotto_ooze_fallen",false)):
  deaths=1
  tell_state="dead"
 else:setup_ooze()
 follow()
 save_session()

func follow():
 cam.position=hero.position+Vector3(1.,11.,9.2)
 cam.look_at(hero.position+Vector3(0.,0.,-.8))

func stone(tex:Texture2D,c:Color,repeat:float)->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_texture=tex
 m.albedo_color=c
 m.roughness=.91
 m.uv1_triplanar=true
 m.uv1_world_triplanar=true
 m.uv1_scale=Vector3.ONE*repeat
 return m

func brick(p:Vector3,siz:Vector3,mat:Material,solid:=false,route_block:=false):
 var q:=MeshInstance3D.new()
 var b:=BoxMesh.new()
 b.size=siz
 q.mesh=b
 q.material_override=mat
 q.position=ANCHOR+p
 add_child(q)
 if not solid:return
 var body:=StaticBody3D.new()
 var shape:=BoxShape3D.new()
 shape.size=siz
 var c:=CollisionShape3D.new()
 c.shape=shape
 body.add_child(c)
 q.add_child(body)
 if route_block:obstacles.append(Rect2(Vector2(q.position.x-siz.x*.5,q.position.z-siz.z*.5),Vector2(siz.x,siz.z)).grow(.39))

func lamp(at:Vector3,col:Color,energy:float,distance:float):
 var l:=OmniLight3D.new()
 l.position=ANCHOR+at
 l.light_color=col
 l.light_energy=energy
 l.omni_range=distance
 l.omni_attenuation=1.32
 add_child(l)

func build_pocket():
 layout=preload("res://ГеометрияГрота.gd").new()
 add_child(layout)
 layout.position=ANCHOR
 lamp(Vector3(-5.7,1.8,1.35)*1.4,Color("#ffc179"),2.6,7.)
 lamp(Vector3(-1.7,1.5,-2.325)*1.4,Color("#ffc481"),2.9,6.6)
 lamp(Vector3(2.5,1.2,-4.4)*1.4,Color("#98bbc5"),2.5,7.9)

func tile_at(q:Vector3)->Vector2i:
 return Vector2i(floori((q.x-ANCHOR.x)/1.4),floori((q.z-ANCHOR.z)/1.4))

func land_at(q:Vector3)->bool:
 return layout!=null and layout.walkable.has(tile_at(q))

func clear_segment(a,b):
 if not super.clear_segment(a,b):return false
 for i in range(1,1+maxi(1,ceili(a.distance_to(b)/.2))):
  var q:Vector2=a.lerp(b,float(i)/float(maxi(1,ceili(a.distance_to(b)/.2))))
  if not land_at(Vector3(q.x,0.,q.y)):return false
 return true

func route(point):
 path.clear()
 if not land_at(point):return
 var a:=tile_at(hero.position)
 var z:=tile_at(point)
 if not layout.walkable.has(a):return
 var here:=Vector2(hero.position.x,hero.position.z)
 var goal:=Vector2(point.x,point.z)
 if clear_segment(here,goal):
  path=[goal]
  return
 var local_grid:=AStarGrid2D.new()
 local_grid.region=Rect2i(-7,-5,14,10)
 local_grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 local_grid.update()
 local_grid.fill_solid_region(local_grid.region,true)
 for coord:Vector2i in layout.walkable:local_grid.set_point_solid(coord,false)
 for k:Vector2i in local_grid.get_id_path(a,z).slice(1):
  path.append(Vector2(ANCHOR.x,ANCHOR.z)+(Vector2(k)+Vector2.ONE*.5)*1.4)
 if not path.is_empty():path.append(goal)

func save_session()->bool:
 if not super.save_session():return false
 var cfg:=ConfigFile.new()
 var filename:="user://test-ui.cfg" if "--test-ui" in OS.get_cmdline_user_args() else "user://options.cfg"
 if cfg.load(filename)!=OK:return false
 cfg.set_value("session","grotto_ooze_fallen",deaths>0)
 cfg.set_value("session","grotto_active",true)
 cfg.set_value("session","grotto_surface_return",get_tree().get_meta("grotto_surface_return",Vector3(216.,.78,92.961)))
 return cfg.save(filename)==OK

func _unhandled_input(e):
 if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and panel.mode=="" and not panel.aim:
  var target_pos:=ANCHOR+Vector3(-7.,0.,-3.)*1.4
  if hero.position.distance_to(target_pos)<1.9 and cam.unproject_position(target_pos+Vector3.UP).distance_to(e.position)<60.:
   exits+=1
   save_session()
   retain_transition()
   var t:=get_tree()
   t.set_meta("grotto_active",false)
   t.set_meta("grotto_ooze_fallen",deaths>0)
   t.set_meta("checkpoint",t.get_meta("grotto_surface_return",Vector3(216.,.78,92.961)))
   t.set_meta("grotto_returned",true)
   t.change_scene_to_file("res://Сцены/Мир.tscn")
   return
 super._unhandled_input(e)

func setup_ooze():
 var model:=preload("res://Ресурсы CC0/Слизь/Ooze.glb").instantiate() as Node3D
 ooze=Node3D.new()
 ooze.name="СлизьГрота"
 ooze.set_meta("encounter_id",ENCOUNTER_ID)
 ooze.set_meta("hp",86.)
 ooze.set_meta("armor",2.)
 ooze.set_meta("timer",1.e8) # Only local telegraphed strikes; no generic melee contact damage.
 add_child(ooze)
 ooze.add_child(model)
 model.scale=Vector3.ONE*.57
 ooze.position=ANCHOR+POINT+Vector3.UP*.01
 var texture:Texture2D=preload("res://Ресурсы CC0/Слизь/T_OozeContents.png")
 var skin_mask:Texture2D=preload("res://Ресурсы CC0/Слизь/T_Ooze.png")
 for p:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  if String(p.name).begins_with("OozeBody"):
   var s:=Shader.new()
   s.code="""shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley;
uniform sampler2D specks;
void fragment(){
 vec4 mask=texture(specks,UV);
 float edge=pow(1.-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.),1.8);
 ALBEDO=mix(vec3(.103,.178,.105),vec3(.254,.367,.177),clamp(edge*.74+mask.r*.27,0.,1.));
 EMISSION=vec3(.10,.16,.080)*edge*.42;
 ROUGHNESS=.43;
 SPECULAR=.43;
 ALPHA=clamp(.39+edge*.35+mask.g*.11,.36,.83);
}
"""
   var m:=ShaderMaterial.new()
   m.shader=s
   m.render_priority=1
   m.set_shader_parameter("specks",skin_mask)
   p.set_surface_override_material(0,m)
   p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  elif String(p.name).begins_with("OozeContents"):
   var bones:=StandardMaterial3D.new()
   bones.albedo_texture=texture
   bones.roughness=.88
   p.set_surface_override_material(0,bones)
 clip=model.find_children("*","AnimationPlayer",true,false)[0]
 # Locomotion moves the encounter node once, without the asset's baked forward shift.
 var source_lib:=clip.get_animation_library("")
 var library:=source_lib.duplicate(true) as AnimationLibrary
 clip.remove_animation_library("")
 clip.add_animation_library("",library)
 var crawl:=clip.get_animation("Crawl")
 for j in range(crawl.get_track_count()-1,-1,-1):
  if String(crawl.track_get_path(j)).get_slice(":",1)!="Motion":continue
  if crawl.track_get_type(j)==Animation.TYPE_POSITION_3D:
   crawl.remove_track(j)
   crawl_motion_tracks+=1
 select_clip("Idle",true)
 enemies.append(ooze)
 windup_ring=MeshInstance3D.new()
 var ring:=TorusMesh.new()
 ring.inner_radius=.74
 ring.outer_radius=.79
 ring.rings=48
 ring.ring_segments=12
 windup_ring.mesh=ring
 windup_ring.name="Предупреждение"
 rim=StandardMaterial3D.new()
 rim.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 rim.albedo_color=Color("#eb9554")
 rim.emission_enabled=true
 rim.emission=Color("#ea8a45")
 rim.emission_energy_multiplier=.45
 windup_ring.material_override=rim
 windup_ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(windup_ring)
 windup_ring.hide()

func select_clip(k:String,repeat:bool=false):
 if not is_instance_valid(clip) or not clip.has_animation(k):return
 if clip.current_animation==k and clip.is_playing():return
 var seq:=clip.get_animation(k)
 if repeat:seq.loop_mode=Animation.LOOP_LINEAR
 clip.play(k,.08)

func _physics_process(dt):
 super._physics_process(dt)
 if hero.position.y<-.7:
  fled+=1
  hero.position=ANCHOR+START+Vector3.UP*.03
  hero.velocity=Vector3.ZERO
  path.clear()
 if not is_instance_valid(ooze):return
 if tell_state=="dead":return
 if panel.mode!="":return
 var d=Vector3(hero.position.x-ooze.position.x,0.,hero.position.z-ooze.position.z)
 var distance=d.length()
 match tell_state:
  "tell":
   timer_local-=dt
   windup_ring.scale=Vector3.ONE*(.64+.42*(1.-clampf(timer_local/.67,0.,1.)))
   if timer_local<=0.:
    windup_ring.hide()
    strikes+=1
    var qualifies=distance<=2.48 and d.normalized().dot(heading)>.38 and visible_from(ooze.position+Vector3.UP*.62,hero.position) and clear_segment(Vector2(ooze.position.x,ooze.position.z),Vector2(hero.position.x,hero.position.z))
    if qualifies:
     var before=hp
     take_hit({"physical":14.})
     if hp<before:landed+=1
    tell_state="recover"
    timer_local=.76
  "recover":
   timer_local-=dt
   if timer_local<=0.:tell_state="rest"
  "rest":
   if distance<2.30:
    heading=d.normalized()
    ooze.rotation.y=atan2(heading.x,heading.z)
    queued_target=hero.position
    tells+=1
    tell_state="tell"
    timer_local=.67
    windup_ring.position=queued_target+Vector3.UP*.014
    windup_ring.show()
    select_clip("Lash")
   elif distance<7.0 and clear_segment(Vector2(ooze.position.x,ooze.position.z),Vector2(hero.position.x,hero.position.z)):
    var step=ooze.position+d.normalized()*1.14*dt
    if land_at(step):ooze.position=step
    ooze.rotation.y=atan2(d.x,d.z)
    select_clip("Crawl",true)
   else:select_clip("Idle",true)
 if tell_state=="tell":
  hud.text="Слизь собирается ударить"
 else:
  hud.text="Слизь грота · %d HP"%int(ooze.get_meta("hp"))
 if is_instance_valid(target) and target==ooze:
  panel.status.text="Слизь грота · %d HP"%int(ooze.get_meta("hp"))

func finish_weapon_contact(mark:Node3D,health:float)->void:
 if not is_instance_valid(ooze) or mark!=ooze:
  super.finish_weapon_contact(mark,health)
  return
 if tell_state=="dead":return
 mark.set_meta("hp",health)
 if health>0.:return
 deaths+=1
 tell_state="dead"
 save_session()
 enemies.erase(mark)
 if target==mark:target=null
 chase=false
 path.clear()
 windup_ring.hide()
 select_clip("Death")
 hud.text="Слизь грота повержена"
 await get_tree().create_timer(.92).timeout
 if is_instance_valid(mark):mark.hide()
