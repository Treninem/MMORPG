extends RefCounted
## Physical attacks and weapon-specific mastery, evaluated at release and impact.
const KINDS={"bow":{"reach":12.,"base":6.,"cooldown":1.18,"windup":.25},"spear":{"reach":3.55,"base":11.,"cooldown":.82,"windup":.18}}
const ARROW_PATH="res://Ресурсы игры/Дальнее оружие/Arrow.glb"
var world:Node3D
var swing:Dictionary={}
var flight:Array[Dictionary]=[]
var pose_time:=0.
var combat_clock:=0.
var bow_slow_ready:=0.
# Reuses the existing fatigue pool: spend 4 of the remaining 100 - fatigue.
const SPEAR_EFFORT:=4.
var spear_travel:=0.
var spear_exhausted_until:=0.
var bow_stationary:=0.
var bow_still_ready:=0.
var previous_bow_position:=Vector2.INF
var pose_kind:=""
var ik:Array[SkeletonIK3D]=[]
var hands:Array[Marker3D]=[]
func prepare(w:Node3D,rig:Skeleton3D)->void:
 world=w
 for suffix in ["l","r"]:
  var target:=Marker3D.new()
  w.hero.add_child(target)
  hands.append(target)
  var solver:=SkeletonIK3D.new()
  solver.root_bone=StringName("upperarm_"+suffix)
  solver.tip_bone=StringName("hand_"+suffix)
  solver.override_tip_basis=false
  rig.add_child(solver)
  solver.target_node=solver.get_path_to(target)
  ik.append(solver)
func active()->bool:return KINDS.has(world.weapon_id)
func weapon_reach(kind:String)->float:
 return float(KINDS[kind].reach)+world.branch_bonus("bow_reach" if kind=="bow" else "spear_reach")
func weapon_cooldown(kind:String)->float:
 var base:=float(KINDS[kind].cooldown)
 return maxf(.4,base-world.branch_bonus("spear_recovery")) if kind=="spear" else base
func spear_cost()->float:
 return maxf(1.,SPEAR_EFFORT-(world.branch_bonus("spear_moving_cost") if spear_travel>=2. else 0.))
func spear_step(moved:float)->void:
 if world.weapon_id=="spear" and world.hero.is_on_floor():
  spear_travel=minf(2.,spear_travel+moved)
func reach()->float:return weapon_reach(world.weapon_id) if active() else 1.9
func center(target:Node3D)->Vector3:return target.global_position+Vector3.UP*.85
func clear_line(a:Vector3,b:Vector3)->bool:
 return world.clear_segment(Vector2(a.x,a.z),Vector2(b.x,b.z))
func allowed(mark:Node3D,limit:float)->bool:
 return is_instance_valid(mark) and mark.visible and mark in world.enemies and world.hero.global_position.distance_to(mark.global_position)<=limit and clear_line(world.hero.global_position,mark.global_position)
func start(mark:Node3D)->bool:
 if not active() or not swing.is_empty() or world.cooldowns[0]>0. or not allowed(mark,reach()):return false
 var kind:String=world.weapon_id
 var data:Dictionary=KINDS[kind]
 if kind=="spear":
  var cost:=spear_cost()
  if 100.-world.fatigue<cost:
   spear_exhausted_until=combat_clock+.25
   return false
  world.fatigue+=cost
  spear_travel=0.
  spear_exhausted_until=0.
 var offset:Vector3=mark.global_position-world.hero.global_position
 world.hero.rotation.y=atan2(offset.x,offset.z)
 world.anim.play("Idle",.08)
 world.attack_time=.54
 world.cooldowns[0]=weapon_cooldown(kind)
 var bonus={}
 for key in ["bow_crit","bow_slow","bow_armor_cut","bow_damage"] if kind=="bow" else ["spear_far_crit","spear_damage","spear_outer_armor"]:
  bonus[key]=world.branch_bonus(key)
 swing={"id":kind,"mark":weakref(mark),"remaining":data.windup,"stats":world.attack_stats(0),"bonuses":bonus,"reach":weapon_reach(kind)}
 pose_time=.52
 pose_kind=kind
 for solver in ik:
  solver.interpolation=0.
  solver.start()
 return true
func tick(dt:float)->void:
 combat_clock+=dt
 var current:=Vector2(world.hero.global_position.x,world.hero.global_position.z)
 var trained:bool=world.weapon_id=="bow" and world.branch_bonus("bow_still_damage")>0.
 if trained and world.hero.is_on_floor() and previous_bow_position.is_finite() and current.distance_squared_to(previous_bow_position)<.000001:
  bow_stationary=minf(1.,bow_stationary+dt)
 else:bow_stationary=0.
 previous_bow_position=current if trained else Vector2.INF
 if not swing.is_empty():
  swing.remaining-=dt
  if swing.remaining<=0.:
   var shot:=swing
   swing={}
   var mark=shot.mark.get_ref()
   var kind:String=shot.id
   if world.weapon_id==kind and allowed(mark,shot.reach):
    if kind=="bow":send(shot,mark)
    else:impact(shot,mark)
 for i in range(flight.size()-1,-1,-1):
  var entry:=flight[i]
  var model:Node3D=entry.model
  entry.remaining-=dt
  if entry.remaining>0.:
   var fraction:=1.-float(entry.remaining)/float(entry.duration)
   model.global_position=entry.from.lerp(entry.to,fraction)
   continue
  var mark=entry.mark.get_ref()
  if is_instance_valid(mark) and (mark.global_position+Vector3.UP*.85).distance_to(entry.to)<=.60 and clear_line(entry.from,entry.to):
   impact(entry,mark)
  model.queue_free()
  flight.remove_at(i)
 if pose_time<=0.:return
 pose_time=maxf(0.,pose_time-dt)
 if pose_time<=0. or world.weapon_id!=pose_kind:
  for solver in ik:solver.stop()
  if world.weapon_id==pose_kind and world.weapon.get_child_count():
   var visual:Node3D=world.weapon.get_child(0)
   var data=world.Profiles.WEAPONS[pose_kind]
   visual.top_level=false
   visual.position=Vector3.ZERO
   visual.rotation=data.angles
   visual.scale=Vector3.ONE*data.scale
  pose_time=0.
  return
 var phase:=1.-pose_time/.52
 var blend:=smoothstep(0.,.20,phase)*(1.-smoothstep(.76,1.,phase))
 if pose_kind=="bow":
  hands[0].position=Vector3(-.25,1.30,.42)
  hands[1].position=Vector3(.14,1.42,lerpf(.43,.16,smoothstep(.04,.44,phase)))
 else:
  hands[0].position=Vector3(.10,1.14,.28)
  hands[1].position=Vector3(.26,1.15,.10+sin(PI*clampf(phase*.95,0.,1.))*.44)
 for solver in ik:solver.interpolation=blend
 present()

func present()->void:
 if pose_time<=0. or world.weapon_id!=pose_kind:return
 if world.weapon.get_child_count():
  var visual:Node3D=world.weapon.get_child(0)
  var direction:Vector3=world.hero.global_basis.z
  var forward:=Basis.looking_at(direction,Vector3.UP,true)
  var style:=Basis(Vector3.UP,-PI/2.) if pose_kind=="bow" else Basis(Vector3.RIGHT,PI/2.)
  visual.top_level=true
  visual.global_transform=Transform3D((forward*style).scaled(Vector3.ONE*float(world.Profiles.WEAPONS[pose_kind].scale)),world.grip.global_position)
func send(shot:Dictionary,mark:Node3D)->void:
 var scene=load(ARROW_PATH)
 if not scene is PackedScene:return
 var actor:Node3D=scene.instantiate()
 world.add_child(actor)
 var source:Vector3=world.hero.global_position+Vector3.UP*1.14+world.hero.global_basis.z*.38
 var goal:=center(mark)
 if source.distance_squared_to(goal)<.001:
  actor.queue_free()
  return
 actor.global_position=source
 actor.look_at(goal,Vector3.UP,true)
 actor.scale=Vector3.ONE*.23
 var duration:=maxf(.07,source.distance_to(goal)/24.)
 shot.merge({"from":source,"to":goal,"model":actor,"duration":duration,"remaining":duration},true)
 shot["release_distance"]=world.hero.global_position.distance_to(mark.global_position)
 var still_damage:float=world.branch_bonus("bow_still_damage")
 if still_damage>0. and bow_stationary>=1. and combat_clock>=bow_still_ready:
  shot["still_damage"]=still_damage
  bow_stationary=0.
  bow_still_ready=combat_clock+5.
 flight.append(shot)
func impact(shot:Dictionary,mark:Node3D)->void:
 if not is_instance_valid(mark) or not mark.visible or mark not in world.enemies:return
 var data:=hit_packet(shot,mark)
 var dealt:float=world.weapon_contact(mark,data.stats,data.packet)
 if dealt>0. and is_instance_valid(mark) and mark in world.enemies:apply_slow(shot,mark)

func hit_packet(shot:Dictionary,mark:Node3D)->Dictionary:
 var stats:Dictionary=shot.stats.duplicate(true)
 var b:Dictionary=shot.get("bonuses",{})
 var kind:String=shot.id
 var distance:float=shot.get("release_distance",world.hero.global_position.distance_to(mark.global_position))
 var power:float=KINDS[kind].base
 var armor_cut:=0.
 if kind=="bow":
  power+=b.get("bow_damage",0.)+shot.get("still_damage",0.)
  stats.crit=minf(.6,stats.get("crit",.05)+b.get("bow_crit",0.))
  if distance>=8.:armor_cut=b.get("bow_armor_cut",0.)
 else:
  if distance>3.:stats.crit=minf(.6,stats.get("crit",.05)+b.get("spear_far_crit",0.))
  if distance>=float(shot.get("reach",KINDS[kind].reach))*2./3.:armor_cut=b.get("spear_outer_armor",0.)
  power+=b.get("spear_damage",0.)
 if armor_cut>0.:stats["pen"]=minf(armor_cut,maxf(0.,mark.get_meta("armor",0.)))
 return {"stats":stats,"packet":{"physical":power}}

func apply_slow(shot:Dictionary,mark:Node3D)->void:
 var amount:float=shot.get("bonuses",{}).get("bow_slow",0.)
 if shot.id!="bow" or amount<=0. or combat_clock<bow_slow_ready or not mark.get_meta("ranged_moving",false):return
 if mark.name=="Босс" or mark.get_meta("boss",false):return
 mark.set_meta("ranged_slow_until",combat_clock+1.5)
 mark.set_meta("ranged_slow_fraction",amount)
 bow_slow_ready=combat_clock+6.

func movement_factor(mark:Node3D)->float:
 return 1.-float(mark.get_meta("ranged_slow_fraction",0.)) if combat_clock<float(mark.get_meta("ranged_slow_until",0.)) else 1.
