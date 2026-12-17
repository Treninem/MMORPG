extends RefCounted
## Seven seeded traits per individual. Creature models and rewards are not behaviour scripts.
enum State {PATROL, ALERT, FLEE, HUNT, RETURN, DEFEND}
const TRAITS:=["fear","aggression","confidence","social","territory","alertness","endurance","caution","persistence","defense"]
const SPECIES := {
 "deer":{"title":"Олень","hp":32.,"flee":3.35,"radius":.47,"height":1.05,"defense_damage":5.,"xp":8,"drops":{"meat":2,"bone":1},"ranges":[[.48,.68],[.02,.08],[.26,.45],[.42,.65],[.12,.28],[.37,.54],[.58,.78],[.45,.64],[.25,.48],[.30,.65]]},
 "fox":{"title":"Лиса","hp":22.,"flee":3.8,"radius":.31,"height":.57,"defense_damage":3.,"xp":5,"drops":{"meat":1},"ranges":[[.55,.72],[.05,.14],[.22,.44],[.08,.27],[.24,.44],[.57,.79],[.50,.72],[.58,.81],[.22,.48],[.40,.74]]},
 "hare":{"title":"Заяц","hp":14.,"flee":4.1,"radius":.23,"height":.39,"defense_damage":2.,"xp":4,"drops":{"meat":1},"ranges":[[.86,.99],[.0,.03],[.05,.19],[.12,.24],[.06,.21],[.72,.92],[.33,.54],[.50,.88],[.12,.42],[.27,.92]]},
 "wolf":{"title":"Волк","hp":70.,"flee":3.8,"radius":.50,"height":1.10,"defense_damage":7.,"xp":24,"drops":{"meat":1,"bone":1},"ranges":[[.11,.29],[.76,.94],[.59,.84],[.72,.94],[.62,.86],[.48,.72],[.61,.84],[.28,.53],[.64,.88],[.58,.87]]},
}
static func traits(species:String,individual_id:String)->Dictionary:
 var rng:=RandomNumberGenerator.new()
 rng.seed=("wildlife:v1:"+species+":"+individual_id).hash()
 var result:Dictionary={}
 for i in TRAITS.size():
  var bounds:Array=SPECIES[species].ranges[i]
  result[TRAITS[i]]=rng.randf_range(bounds[0],bounds[1])
 return result

static func leash(p:Dictionary)->float:
 return 8.+float(p.territory)*7.+float(p.endurance)*3.

static func dry_ground(w:Node3D,point:Vector2,height:float)->bool:
 var t=w.terrain
 if t.rivers_enabled and absf(point.x-t.rivers.center(point.y))<t.rivers.width(point.y,t.sea_enabled) and height<=t.rivers.LEVEL+.04:return false
 if t.sea_enabled and t.sea.sea_at(point.x,point.y) and height<=t.sea.SEA+.04:return false
 return true

static func escape(w:Node3D,here:Vector2,hunter:Vector2,home:Vector2,limit:float)->Vector2:
 var away:=here-hunter
 if away.length_squared()<.001:away=Vector2.RIGHT
 var old_height:float=w.terrain.ground_y(here.x,here.y)
 var bounds:Rect2=w.terrain.exterior_bounds(.35)
 for angle in [0.,.70,-.70,1.30,-1.30]:
  var heading:=away.normalized().rotated(angle)
  var point:=here+heading*1.35
  var mid:=here.lerp(point,.5)
  if not bounds.has_point(point):continue
  if point.distance_to(home)>limit and point.distance_to(home)>here.distance_to(home):continue
  var mid_y:float=w.terrain.ground_y(mid.x,mid.y)
  var end_y:float=w.terrain.ground_y(point.x,point.y)
  if absf(mid_y-old_height)>.23 or absf(end_y-old_height)>.40:continue
  if not dry_ground(w,mid,mid_y) or not dry_ground(w,point,end_y):continue
  if w.clear_segment(here,point):return heading
 return Vector2.ZERO

static func decide(p:Dictionary,distance:float,home_distance:float,health:float,alarm:float,near_pack:=0,pack_alert:=false,opponent_power:=.5,escape_open:=true)->State:
 var detection:=3.+float(p.alertness)*9.
 var threat:=clampf(1.-distance/detection,0.,1.)
 var fear:float=p.fear*(.55+threat*.46)+(1.-health)*.50+p.caution*(opponent_power-.5)*.30
 if alarm>0.:fear+=.42
 var courage:float=p.confidence*.48+p.aggression*.42+p.social*minf(2.,float(near_pack))*.15
 var attack_score:float=p.aggression*.55+p.territory*.21+p.social*.14+threat*.12-opponent_power*p.caution*.09
 if not escape_open and distance<1.6 and (alarm>0. or p.aggression>.47):
  var push_back:float=p.defense*.61+p.confidence*.30+health*.15-opponent_power*p.caution*.22
  return State.DEFEND if push_back>.49 else State.ALERT
 if home_distance>leash(p):return State.RETURN
 if p.aggression>.47:
  if fear>courage+.08 and (threat>0. or alarm>0.):return State.FLEE if escape_open else State.RETURN
  if attack_score>.56 and (distance<detection or (alarm>0. and distance<detection+float(p.persistence)*5.) or (pack_alert and p.social>.60)):return State.HUNT
  return State.RETURN
 if alarm>0. or (distance<detection and fear>courage+.49 and threat>.22):return State.FLEE if escape_open else State.ALERT
 if distance<detection:return State.ALERT
 return State.PATROL
