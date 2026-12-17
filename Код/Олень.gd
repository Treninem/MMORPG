extends Node3D
## Huntable wildlife; species data is required at placement, not inferred from a mesh.
const PICK_LAYER := 1 << 9
const Brain=preload("res://Код/ПоведениеЖивотных.gd")
const PATH = [Vector2(12,-21),Vector2(13.5,-23),Vector2(16,-23)]
const SPEED = .92
@export_enum("deer","fox","hare") var species_id:String="deer"
@export var waypoints := PackedVector2Array()
var world:Node3D
var player:AnimationPlayer
var data:Dictionary
var character:Dictionary
var step:=0
var heading:=1
var rest:=3.7
var alarm:=0.
var defend_time:=0.
var defense_clip:StringName
var walk:StringName
var idle:StringName
var run:StringName

func _ready() -> void:
 var players=find_children("*","AnimationPlayer",true,false)
 if not players.is_empty():
  player=players[0]
  walk=find_clip("walk")
  idle=find_clip("idle_headlow")
  if idle.is_empty():idle=find_clip("survey")
  if idle.is_empty():idle=find_clip("idle")
  for clip in ["gallop","run","sprint"]:
   run=find_clip(clip)
   if not run.is_empty():break
  if run.is_empty():run=walk
  defense_clip=find_clip("attack_headbutt")
  animate(idle)

func begin_huntable(host:Node3D) -> void:
 world=host
 data=Brain.SPECIES[species_id]
 character=Brain.traits(species_id,str(get_meta("wildlife_id")))
 set_meta("hp",data.hp)
 set_meta("max_hp",data.hp)
 set_meta("combat_display_name",data.title)
 var pick:=Area3D.new()
 pick.collision_layer=PICK_LAYER
 pick.collision_mask=0
 pick.monitoring=false
 pick.monitorable=false
 var hit:=CollisionShape3D.new()
 var capsule:=CapsuleShape3D.new()
 var size:=absf(scale.x)
 capsule.radius=float(data.radius)/size
 capsule.height=maxf(float(data.height),float(data.radius)*2.)/size
 hit.position.y=capsule.height*.5
 hit.shape=capsule
 pick.add_child(hit)
 add_child(pick)

func find_clip(suffix:String) -> StringName:
 for clip in player.get_animation_list():
  if String(clip).to_lower().ends_with(suffix):return clip
 return &""

func animate(clip:StringName,rate:=1.) -> void:
 if not is_instance_valid(player) or clip.is_empty():return
 if player.current_animation==clip:
  player.speed_scale=rate
  return
 player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
 player.speed_scale=rate
 player.play(clip,.19)

func alarm_from_hit() -> void:
 alarm=1.6+float(character.endurance)*2.0+float(character.persistence)*1.3
 rest=0.

func hunt_tick(dt:float) -> void:
 var current:=Vector2(global_position.x,global_position.z)
 var close:bool=current.distance_to(Vector2(world.hero.global_position.x,world.hero.global_position.z))<36.
 visible=close
 if not close:return
 var start:=global_position
 alarm=maxf(0.,alarm-dt)
 var home:Vector2=(PATH[0] if waypoints.size()<2 else waypoints[0])
 var hunter:=Vector2(world.hero.global_position.x,world.hero.global_position.z)
 var distance:=global_position.distance_to(world.hero.global_position)
 defend_time=maxf(0.,defend_time-dt)
 var escape_dir:=Vector2.ZERO
 if alarm>0. or (distance<8. and character.fear>.5):escape_dir=Brain.escape(world,current,hunter,home,Brain.leash(character))
 var decision:=Brain.decide(character,distance,current.distance_to(home),float(get_meta("hp"))/float(data.hp),alarm,0,false,world.animal_opponent_power(),escape_dir!=Vector2.ZERO)
 if defend_time<=.65 or not player or player.current_animation!=defense_clip:
  match decision:
   Brain.State.FLEE:
    var speed:float=float(data.flee)*(.88+float(character.endurance)*.19)*world.encounter_movement_factor(self)
    if escape_dir!=Vector2.ZERO and move_to_point(current,current+escape_dir*speed*dt,dt):animate(run,1.55 if run==walk else 1.)
    else:animate(idle)
   Brain.State.RETURN:
    if move_to_point(current,current.move_toward(home,SPEED*dt),dt):animate(walk)
    else:animate(idle)
   Brain.State.DEFEND:
    if defend_time==0. and distance<1.35 and world.sword_line_open(self):
     # Only a cornered, attacked animal gets a short defensive strike.
     rotation.y=atan2(hunter.x-current.x,hunter.y-current.y)
     if not defense_clip.is_empty():
      player.get_animation(defense_clip).loop_mode=Animation.LOOP_NONE
      player.speed_scale=1.
      player.play(defense_clip,.12)
     world.take_hit({"physical":data.defense_damage})
     defend_time=1.5
   Brain.State.ALERT:
    if alarm>0. or character.fear>.7:animate(idle)
    else:patrol(current,dt)
   _:patrol(current,dt)
 set_meta("ranged_moving",start.distance_squared_to(global_position)>.000001)

func patrol(current:Vector2,dt:float) -> void:
 if rest>0.:
  rest-=dt
  return
 var route=PATH if waypoints.size()<2 else waypoints
 var next_index:=step+heading
 if next_index<0 or next_index>=route.size():
  heading=-heading
  next_index=step+heading
 var goal:Vector2=route[next_index]
 var next:=current.move_toward(goal,SPEED*dt)
 if not move_to_point(current,next,dt):
  rest=2.
  animate(idle)
  return
 if next.distance_squared_to(goal)<.00001:
  step=next_index
  rest=3.25
  animate(idle)
 else:animate(walk)

func move_to_point(current:Vector2,next:Vector2,dt:float)->bool:
 var ground:float=world.terrain.ground_y(next.x,next.y)
 if absf(ground-global_position.y)>.2 or not Brain.dry_ground(world,next,ground) or not world.clear_segment(current,next):return false
 var direction:=next-current
 if direction.length_squared()>0.000001:
  rotation.y=lerp_angle(rotation.y,atan2(direction.x,direction.y),minf(1.,dt*6.))
 global_position=Vector3(next.x,ground,next.y)
 return true
