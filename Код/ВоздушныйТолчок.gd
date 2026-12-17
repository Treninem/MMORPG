extends RefCounted

# Direct spell ID outside the tree and legacy skill/profile arrays.
const ID:=10001
const PATH:=43
const NAME:="Воздушный толчок"
const COST:=6.
const RECOVERY:=4.
const REACH:=6.
const DISTANCE:=1.2
const RADIUS:=.38
const MAX_TOTAL_STEP:=.35
const STEP_COUNT:=6
const IMPACT_SPAN:=.24
const RETICLE:=Color("dcdac6")
const REASON={
 "empty":"Выбери цель.",
 "range":"Цель вне дальности.",
 "target":"Нужна видимая цель.",
 "sight":"Цель за препятствием.",
 "wall":"Впереди препятствие.",
 "occupied":"Место занято.",
 "ground":"Впереди нет опоры.",
 "ledge":"Нельзя толкнуть с обрыва.",
 "water":"Нельзя толкнуть в воду.",
 "immune":"Босса нельзя оттолкнуть.",
 "scope":"Эту цель нельзя оттолкнуть.",
 "mana":"Не хватает маны.",
 "recovering":"Толчок ещё восстанавливается."
}
var clock:=0.
var ready_at:=0.
var notice:=""
var notice_until:=0.
var breeze:ImmediateMesh

func available(w)->bool:
 return w.tree_route().has(PATH)

func feedback(key:String)->void:
 notice=REASON.get(key,"")
 notice_until=clock+1.6

func can_aim(w)->bool:
 if not available(w):return false
 if clock<ready_at:
  feedback("recovering")
  return false
 if w.mp<COST:
  feedback("mana")
  return false
 notice=""
 return true

func cast(w,mark:Node3D)->bool:
 if ID not in w.panel.assign or not can_aim(w):return false
 var result:=displace(w,mark)
 feedback(result)
 return result=="pushed"

func displace(w,mark:Node3D)->String:
 if not is_instance_valid(mark):return "empty"
 if not mark.visible or mark.is_queued_for_deletion() or mark not in w.enemies or w.story.is_shadow(mark):return "target"
 if w.crypt and not w.terrain.sight(mark.position):return "target"
 if w.hero.global_position.distance_to(mark.global_position)>REACH:return "range"
 if mark.name=="Босс" or mark.get_meta("boss",false):return "immune"
 if w.mine.floor_id>0 or not mark.has_meta("actor"):return "scope"
 if not w.ranged_weapon.allowed(mark,REACH):return "sight"
 var start:Vector3=mark.global_position
 var offset:Vector3=start-w.hero.global_position
 var forward:=Vector3(offset.x,0.,offset.z)
 if forward.length()<.4:return "target"
 forward=forward.normalized()
 var side:=Vector3(-forward.z,0.,forward.x)
 var space:PhysicsDirectSpaceState3D=w.get_world_3d().direct_space_state
 var line:=PhysicsRayQueryParameters3D.create(w.hero.global_position+Vector3.UP*.66,start+Vector3.UP*.58,1,[w.hero.get_rid()])
 if not space.intersect_ray(line).is_empty():return "sight"
 var body:=SphereShape3D.new()
 body.radius=RADIUS
 var torso:=PhysicsShapeQueryParameters3D.new()
 torso.shape=body
 torso.collision_mask=1
 torso.exclude=[w.hero.get_rid()]
 var previous:=start
 for n in range(1,STEP_COUNT+1):
  var raw:=start+forward*(DISTANCE*n/STEP_COUNT)
  var next:=raw
  for s in [0.,-.24,.24]:
   var sample:Vector3=Vector3(raw.x,previous.y,raw.z)+side*float(s)
   var floor_ray:=PhysicsRayQueryParameters3D.create(sample+Vector3.UP*.26,sample-Vector3.UP*.36,1,[w.hero.get_rid()])
   var hit:=space.intersect_ray(floor_ray)
   if hit.is_empty() or hit.normal.y<.75:return "ground"
   if absf(float(hit.position.y)-start.y)>MAX_TOTAL_STEP:return "ledge"
   if not w.crypt and w.terrain.rivers_enabled and absf(sample.x-w.terrain.rivers.center(sample.z))<w.terrain.rivers.width(sample.z,w.terrain.sea_enabled) and hit.position.y<=w.terrain.rivers.LEVEL+.04:return "water"
   if not w.crypt and w.terrain.sea_enabled and sample.z>w.terrain.sea.shoreline(sample.x)-8. and hit.position.y<=w.terrain.sea.SEA+.04:return "water"
   if is_zero_approx(s):next.y=hit.position.y
  var head_from:=previous+Vector3.UP*.58
  var head_to:=next+Vector3.UP*.58
  if not w.clear_segment(Vector2(previous.x,previous.z),Vector2(next.x,next.z)):return "wall"
  torso.transform=Transform3D(Basis.IDENTITY,head_from)
  torso.motion=Vector3.ZERO
  if not space.intersect_shape(torso,1).is_empty():return "wall"
  torso.motion=head_to-head_from
  var fraction:=space.cast_motion(torso)
  if fraction.size()!=2 or fraction[0]<.999:return "wall"
  torso.transform.origin=head_to
  torso.motion=Vector3.ZERO
  if not space.intersect_shape(torso,1).is_empty():return "wall"
  for other in w.enemies:
   if other==mark or not is_instance_valid(other) or other.is_queued_for_deletion():continue
   var gap:Vector3=other.global_position-next
   if absf(gap.y)<.8 and Vector2(gap.x,gap.z).length()<RADIUS*2:return "occupied"
  previous=next
 # Only approved displacement commits. There is no strike, slow, attack timer or permanent state.
 mark.global_position=previous
 w.mp-=COST
 ready_at=clock+RECOVERY
 w.hero.rotation.y=atan2(forward.x,forward.z)
 w.attack_time=.33
 w.anim.play("Spell_Simple_Shoot",.1)
 impact(w,start,previous,forward)
 return "pushed"


# Three faint air strokes in true world space. Default depth testing prevents leaking through geometry.
func impact(w:Node3D,start:Vector3,finish:Vector3,forward:Vector3)->void:
 if breeze==null:
  breeze=ImmediateMesh.new()
  breeze.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
  for lane in [-1,0,1]:
   for i in 7:
    for vertex in [Vector2(i,0),Vector2(i+1,0),Vector2(i+1,1),Vector2(i,0),Vector2(i+1,1),Vector2(i,1)]:
     var t:float=vertex.x/7.
     var width:float=.02+.027*sin(t*PI)
     var x:float=float(lane)*(.11+.12*t)+(vertex.y-.5)*width
     breeze.surface_add_vertex(Vector3(x,.045*sin(t*PI)+float(lane)*.06,t*.72))
  breeze.surface_end()
 var ring:=MeshInstance3D.new()
 ring.name="ВоздушныйОтклик"
 ring.mesh=breeze
 ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var tint:=StandardMaterial3D.new()
 tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 tint.cull_mode=BaseMaterial3D.CULL_DISABLED
 tint.no_depth_test=false
 tint.albedo_color=Color(.89,.88,.76,.76)
 ring.material_override=tint
 w.add_child(ring)
 ring.global_position=start+Vector3.UP*.66
 ring.rotation.y=atan2(forward.x,forward.z)
 var pulse:=ring.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel(true)
 pulse.tween_property(ring,"global_position",finish+Vector3.UP*.72,IMPACT_SPAN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 pulse.tween_property(tint,"albedo_color:a",0.,IMPACT_SPAN)
 pulse.chain().tween_callback(ring.queue_free)
