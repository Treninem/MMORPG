extends Node3D
## Calm wildlife. Does not participate in combat, interaction, loot or saves.
const PATH = [Vector2(12,-21),Vector2(13.5,-23),Vector2(16,-23)]
@export var waypoints := PackedVector2Array()
const SPEED = .92
var world:Node3D
var player:AnimationPlayer
var step:=0
var heading:=1
var rest:=3.7
var walk:StringName
var idle:StringName
func _ready() -> void:
 add_to_group("peaceful_wildlife")
 var branch:Node=get_parent()
 while branch and not branch.has_method("clear_segment"):branch=branch.get_parent()
 if not branch:
  set_physics_process(false)
  return
 world=branch
 var players=find_children("*","AnimationPlayer",true,false)
 if players.is_empty():
  set_physics_process(false)
  return
 player=players[0]
 walk=find_clip("walk")
 idle=find_clip("idle_headlow")
 if idle.is_empty():idle=find_clip("idle")
 animate(idle)

func find_clip(suffix:String) -> StringName:
 for clip in player.get_animation_list():
  if String(clip).to_lower().ends_with(suffix):return clip
 return &""

func animate(clip:StringName) -> void:
 if clip.is_empty() or player.current_animation==clip:return
 player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
 player.play(clip,.19)

func _physics_process(dt:float) -> void:
 if not is_instance_valid(world) or world.panel==null or world.panel.mode!="":return
 if rest>0.:
  rest-=dt
  return
 var route = PATH if waypoints.size()<2 else waypoints
 var next_index:=step+heading
 if next_index<0 or next_index>=route.size():
  heading=-heading
  next_index=step+heading
 var current:=Vector2(global_position.x,global_position.z)
 var goal:Vector2=route[next_index]
 var next:=current.move_toward(goal,SPEED*dt)
 var ground:float=world.terrain.ground_y(next.x,next.y)
 if absf(ground-global_position.y)>.2 or not world.clear_segment(current,next):
  rest=2.
  animate(idle)
  return
 var direction:=goal-current
 if direction.length_squared()>0.0001:
  rotation.y=lerp_angle(rotation.y,atan2(direction.x,direction.y),minf(1.,dt*6.))
 global_position=Vector3(next.x,ground,next.y)
 if next.distance_squared_to(goal)<.00001:
  step=next_index
  rest=3.25
  animate(idle)
 else:animate(walk)
