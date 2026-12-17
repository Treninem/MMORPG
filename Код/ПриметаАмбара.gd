extends Node3D
## Short local trail; grounds the print plane to terrain, not to the house base.
const PRINTS=[Vector2(-52.84,-159.28),Vector2(-53.31,-159.70),Vector2(-53.25,-160.37),Vector2(-53.73,-160.83),Vector2(-53.55,-161.48)]
func _ready():
 mark_ground.call_deferred()
func mark_ground():
 if not is_inside_tree() or is_queued_for_deletion():return
 var terrain=get_parent().get_parent().get_parent()
 var material=StandardMaterial3D.new()
 material.albedo_color=Color("2b261b")
 material.roughness=1.
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 var output=SurfaceTool.new()
 output.begin(Mesh.PRIMITIVE_TRIANGLES)
 var offsets=[Vector2(0,.1),Vector2(-.15,-.08),Vector2(-.052,-.15),Vector2(.052,-.15),Vector2(.15,-.08)]
 for point in PRINTS:
  for i in offsets.size():
   var center:Vector2=point+offsets[i].rotated(.35)
   var a:=.131 if i==0 else .05
   var b:=.101 if i==0 else .065
   for j in 8:
    output.add_vertex(on_floor(terrain,center))
    for k in [j+1,j]:
     var turn:=float(k)*TAU/8.
     output.add_vertex(on_floor(terrain,center+Vector2(a*cos(turn),b*sin(turn))))
 var mark=MeshInstance3D.new()
 mark.mesh=output.commit()
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 mark.material_override=material
 mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(mark)
func on_floor(terrain,p:Vector2)->Vector3:
 return to_local(Vector3(p.x,terrain.ground_y(p.x,p.y)+.018,p.y))
