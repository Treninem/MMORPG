extends Node
## Schedule adapted from Treninem/game, scripts/city_npc.gd at 0015b68c491271ea9e02c48881b1f496e1efea5b.
## Existing chunk actors and explicit paths replace the old source's straight-line movement.
const Appearance=preload("res://Код/Оформление.gd")
const DATA_PATH="res://Код/ПоселениеNPC.json"
const RADIUS=2.8
const SPEED=1.65
var world:Node3D
var definitions:Dictionary={}
var actors:Dictionary={}
var unloaded:Dictionary={}
var speaking:=""
var minutes:=480.
func setup(value:Node3D) -> void:
 world=value
 var document=JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
 if document is Dictionary:definitions=document
 minutes=fposmod(float(get_tree().get_meta("villager_clock",480.)),1440.)

func register(actor:Node3D) -> void:
 if not definitions.has(str(actor.name)):return
 var def:Dictionary=definitions[str(actor.name)]
 var id:String=def.id
 var path:PackedVector2Array=[]
 for p in def.points:path.append(Vector2(float(p[0]),float(p[1])))
 var players=actor.find_children("*","AnimationPlayer",true,false)
 var index:int=def.stops[phase()]
 actors[id]={"unit":actor,"def":def,"path":path,"index":index,"toward":index,"anim":players[0] if not players.is_empty() else null}
 var last:Dictionary=unloaded.get(id,{})
 if last.get("phase",-1)==phase():
  actors[id].index=last.index
  actors[id].toward=last.toward
  place(actor,last.point)
 else:place(actor,path[index])
 actor.set_meta("villager_id",id)
 if def.get("look") is Dictionary:
  # The chunk population adds default hair after register(). Replace it only
  # for explicitly styled residents, once the new instance has settled.
  apply_appearance.call_deferred(actor,id,def.look)

func apply_appearance(actor:Node3D,id:String,look:Dictionary) -> void:
 if not is_instance_valid(actor) or actor.is_queued_for_deletion():return
 if not actors.has(id) or actors[id].unit!=actor or actor.get_meta("villager_appearance",false):return
 var rigs=actor.find_children("*","Skeleton3D",true,false)
 if rigs.is_empty():return
 var rig:Skeleton3D=rigs[0]
 var default_hair=rig.get_node_or_null("ГардеробВолос")
 if default_hair is BoneAttachment3D:
  rig.remove_child(default_hair)
  default_hair.queue_free()
 Appearance.style_hero(actor,"Female.gltf"==actor.scene_file_path.get_file(),look)
 actor.set_meta("villager_appearance",true)

func unregister(chunk:Node) -> void:
 for id in actors.keys():
  var actor=actors[id].unit
  if not is_instance_valid(actor):
   actors.erase(id)
  elif chunk.is_ancestor_of(actor):
   unloaded[id]={"phase":phase(),"index":actors[id].index,"toward":actors[id].toward,"point":Vector2(actor.position.x,actor.position.z)}
   actors.erase(id)

func phase() -> int:
 if minutes>=420. and minutes<1020.:return 0
 if minutes>=1020. and minutes<1320.:return 1
 return 2

func place(actor:Node3D,point:Vector2) -> void:
 actor.position=Vector3(point.x,world.terrain.ground_y(point.x,point.y),point.y)

func update(dt:float) -> void:
 minutes=fposmod(minutes+dt*.75,1440.)
 get_tree().set_meta("villager_clock",minutes)
 if speaking!="" and world.panel.mode!="npc":speaking=""
 for id in actors.keys():
  var item:Dictionary=actors[id]
  var actor:Node3D=item.unit
  if not is_instance_valid(actor):continue
  if speaking==id:
   animate(item,"idle")
   continue
  var points:PackedVector2Array=item.path
  var current:int=item.index
  var goal:int=item.def.stops[phase()]
  var position:=Vector2(actor.position.x,actor.position.z)
  var step:int=item.toward
  # Finish the active segment before changing direction at a waypoint.
  if step==current and goal!=current:
   step=current+signi(goal-current)
   item.toward=step
  var destination:=points[step]
  if position.distance_to(destination)<.025:
   animate(item,"idle")
   continue
  var next:=position.move_toward(destination,dt*SPEED)
  if not world.clear_segment(position,next) or absf(world.terrain.ground_y(next.x,next.y)-actor.position.y)>.28:
   animate(item,"idle")
   continue
  var direction:=destination-position
  actor.rotation.y=lerp_angle(actor.rotation.y,atan2(-direction.x,-direction.y),minf(1.,dt*9.))
  place(actor,next)
  if next.distance_to(destination)<.025:
   place(actor,destination)
   item.index=step
  animate(item,"walk")

func animate(item:Dictionary,key:String) -> void:
 if is_instance_valid(item.anim):world.play(item.anim,key)

func nearest() -> String:
 var distance:=RADIUS
 var selected:=""
 for id in actors.keys():
  var actor=actors[id].unit
  if not is_instance_valid(actor):continue
  var candidate:float=actor.position.distance_to(world.hero.position)
  if candidate<distance and world.clear_segment(Vector2(actor.position.x,actor.position.z),Vector2(world.hero.position.x,world.hero.position.z)):
   distance=candidate
   selected=id
 return selected

func talk(selected:String) -> bool:
 if selected.is_empty() or not actors.has(selected):return false
 speaking=selected
 var item:Dictionary=actors[selected]
 world.panel.open_page("npc",item.def.name,592,700,736,242)
 world.panel.label(world.panel.window,"Если с дороги, садись спиной к печи. Так быстрее оттаешь." if selected=="N01" else "Молот трогай. Только сперва возьми, а потом махай.",36,86,664,52,22)
 world.panel.btn(world.panel.window,"До встречи",463,166,235,48,world.panel.close,20)
 return true
