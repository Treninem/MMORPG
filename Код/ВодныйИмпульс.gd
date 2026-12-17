extends RefCounted
## Candidate balance, not approved for release.
# Separate action ID; never a Branches.NODE index and never an array index.
const ID:=10000
const NAME:="Водный импульс"
const WATER_PATH:=55
const BASE_MANA:=8.
const BASE_REACH:=8.
const BASE_DAMAGE:=9.
const SLOW:=.2
const SPAN:=1.5
const RECOVERY:=2.75
const REFUND_RECOVERY:=6.
# Visual only. This node is never serialized or used to resolve damage.
const IMPACT_SPAN:=.30
var impact_mesh:TorusMesh
var clock:=0.
var ready_at:=0.
var refund_ready_at:=0.
func available(w)->bool:
 return w.tree_route().has(WATER_PATH)

func cost(w)->float:
 return maxf(1.,BASE_MANA*(1.-w.branch_bonus("spell_saving")))

func reach(w)->float:
 return BASE_REACH+w.branch_bonus("spell_range")

func can_aim(w)->bool:
 return available(w) and w.mp>=cost(w) and clock>=ready_at

func cast(w,mark:Node3D)->bool:
 if ID not in w.panel.assign or not can_aim(w) or not is_instance_valid(mark):return false
 if not w.ranged_weapon.allowed(mark,reach(w)):return false
 # Spend once on a legal attempt. A true combat miss consumes mana; an empty/blocked click does not.
 w.mp-=cost(w)
 ready_at=clock+RECOVERY
 w.attack_time=.45
 w.hero.rotation.y=atan2(mark.position.x-w.hero.position.x,mark.position.z-w.hero.position.z)
 w.anim.play("Spell_Simple_Shoot",.1)
 var contact:Vector3=mark.global_position
 var dealt:float=w.weapon_contact(mark,{},{"water":BASE_DAMAGE},refund_on_hit.bind(w))
 if dealt>0.:impact(w,contact)
 if dealt>0. and is_instance_valid(mark) and mark in w.enemies and not w.story.is_shadow(mark):
  if mark.name!="Босс" and not mark.get_meta("boss",false):
   mark.set_meta("water_slow_until",clock+SPAN)
 return true

func refund_on_hit(w)->void:
 var amount:float=w.branch_bonus("water_refund")
 if amount<=0. or clock<refund_ready_at:return
 w.mp=minf(w.max_mp(),w.mp+amount)
 refund_ready_at=clock+REFUND_RECOVERY

func impact(w:Node3D,point:Vector3)->void:
 if impact_mesh==null:
  impact_mesh=TorusMesh.new()
  impact_mesh.inner_radius=.92
  impact_mesh.outer_radius=1.
  impact_mesh.rings=32
  impact_mesh.ring_segments=8
 var ring:=MeshInstance3D.new()
 ring.name="ВодныйОтклик"
 ring.mesh=impact_mesh
 ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var tint:=StandardMaterial3D.new()
 tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 tint.no_depth_test=false
 tint.albedo_color=Color(.28,.70,.86,.70)
 ring.material_override=tint
 w.add_child(ring)
 ring.global_position=point+Vector3.UP*.075
 ring.scale=Vector3(.34,.80,.34)
 var fade:=ring.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel(true)
 fade.tween_property(ring,"scale",Vector3(1.05,.80,1.05),IMPACT_SPAN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 fade.tween_property(tint,"albedo_color:a",0.,IMPACT_SPAN)
 fade.chain().tween_callback(ring.queue_free)

func movement_factor(mark:Node3D)->float:
 return 1.-SLOW if float(mark.get_meta("water_slow_until",0.))>clock else 1.
