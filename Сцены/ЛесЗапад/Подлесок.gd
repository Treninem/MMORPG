extends Node3D
## Bounded understory dressing for the western road only; the scene trees own collision.
const GRASS=preload("res://Сцены/ЛесЗапад/Модели/grassbushcc008.png")
const FLOWERS=preload("res://Ресурсы игры/Долина/Flower_3_Group.gltf")
const PETALS=preload("res://Сцены/ЛесЗапад/Лепестки.gdshader")
const MATERIAL=preload("res://Сцены/ЛесЗапад/Трава.gdshader")
@export var field:Rect2
@export_range(.32,.90,.01) var spacing:float=.39
@export var outer_edge:bool=false
@export var seed_value:int
@export var windows:PackedVector3Array
@export var flower_groups:PackedVector3Array

func _ready() -> void:
 dress.call_deferred()

func dress() -> void:
 if not is_inside_tree() or field.size.x<=0. or field.size.y<=0.:return
 var terrain:=get_parent().get_parent().get_parent()
 if not terrain.has_method("ground_y"):return
 var strips:Array=[]
 var nearby:=field.grow(6.)
 for row in terrain.roads:
  var points:PackedVector2Array=row[1]
  var half_width:float=float(row[0])*.5+.18
  for i in range(1,points.size()):
   var a:=points[i-1]
   var b:=points[i]
   if nearby.intersects(Rect2(a.min(b),a.max(b)-a.min(b)).grow(half_width+.8)):
    strips.append([a,b,half_width])
 var crown_centers:PackedVector2Array=[]
 for sibling in get_parent().get_children():
  if ("Tree" in str(sibling.name) or str(sibling.name).begins_with("T-")) and sibling.has_meta("foot"):
   crown_centers.append(Vector2(sibling.position.x,sibling.position.z))
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value
 var transforms:Array[Transform3D]=[]
 var colors:PackedColorArray=[]
 var noise:=FastNoiseLite.new()
 noise.seed=seed_value
 noise.frequency=.11
 var step:=spacing
 for z in range(ceili(field.size.y/step)):
  for x in range(ceili(field.size.x/step)):
   var p:=field.position+Vector2(x*step+rng.randf()*step,z*step+rng.randf()*step)
   if not field.has_point(p):continue
   var edge:=minf(minf(p.y-field.position.y,field.end.y-p.y),(field.end.x-p.x) if field.position.x>=0. else p.x-field.position.x)
   if outer_edge:edge=minf(edge,minf(p.x-field.position.x,field.end.x-p.x))
   var clump:=noise.get_noise_2d(p.x,p.y)*.5+.5
   var dry:=clampf(clump*1.6-.35,.05,.97)
   if rng.randf()>smoothstep(0.,3.2,edge)*lerpf(.43,.98,dry):continue
   var blocked:=false
   for strip in strips:
    var low:Vector2=strip[0].min(strip[1])-Vector2.ONE*3.
    var high:Vector2=strip[0].max(strip[1])+Vector2.ONE*3.
    if p.x<low.x or p.y<low.y or p.x>high.x or p.y>high.y:continue
    var radius:float=strip[2]+.45
    if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,strip[0],strip[1]))<radius*radius:
     blocked=true
     break
   if blocked:continue
   for oval in windows:
    if p.distance_squared_to(Vector2(oval.x,oval.y))<oval.z*oval.z and rng.randf()>.35:
     blocked=true
     break
   if blocked:continue
   var height_scale:=rng.randf_range(.65,1.22)*lerpf(.68,1.16,dry)
   var width_scale:=rng.randf_range(.78,1.25)
   var basis:=Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled_local(Vector3(width_scale,height_scale,width_scale))
   var y:float=terrain.ground_y(p.x,p.y)-.018
   transforms.append(Transform3D(basis,to_local(Vector3(p.x,y,p.y))))
   var crown_distance:=36.
   for stem in crown_centers:
    crown_distance=minf(crown_distance,stem.distance_squared_to(p))
   var crown:=1.-smoothstep(2.4,13.8,crown_distance)
   var green:=Color("505739")
   var gold:=Color("ad753d")
   colors.append(green.lerp(gold,dry).lightened(rng.randf_range(.01,.12)).lerp(Color("28382b"),.78*crown))
 if transforms.is_empty():return
 # Independent 7 m batches keep off-screen grass out of the draw list.
 var batches:Dictionary={}
 for i in transforms.size():
  var at:=transforms[i].origin
  var key:=Vector2i(floori(at.x/7.),floori(at.z/7.))
  if not batches.has(key):batches[key]=[]
  batches[key].append(i)
 var shared_mesh:=grass_cards()
 var mat:=ShaderMaterial.new()
 mat.shader=MATERIAL
 mat.set_shader_parameter("grass",GRASS)
 for key in batches:
  var indices:Array=batches[key]
  var mm:=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.mesh=shared_mesh
  mm.instance_count=indices.size()
  for i in indices.size():
   mm.set_instance_transform(i,transforms[indices[i]])
   mm.set_instance_color(i,colors[indices[i]])
  var node:=MultiMeshInstance3D.new()
  node.name="ТравянойЯрус_%d_%d"%[key.x,key.y]
  node.multimesh=mm
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.material_override=mat
  add_child(node)
 set_meta("forest_grass_count",transforms.size())
 dress_flowers(terrain,rng)

func dress_flowers(terrain:Node,rng:RandomNumberGenerator) -> void:
 var material:=ShaderMaterial.new()
 material.shader=PETALS
 material.set_shader_parameter("pattern",preload("res://Ресурсы игры/Долина/Flowers.png"))
 for group in flower_groups:
  if not field.has_point(Vector2(group.x,group.y)):continue
  for i in 7:
   var p:=Vector2(group.x,group.y)+Vector2.RIGHT.rotated(rng.randf_range(0.,TAU))*rng.randf_range(.18,group.z)
   var safe:=true
   for road in terrain.roads:
    var pts:PackedVector2Array=road[1]
    for j in range(1,pts.size()):
     if p.distance_to(Geometry2D.get_closest_point_to_segment(p,pts[j-1],pts[j]))<float(road[0])*.5+.7:safe=false;break
    if not safe:break
   if not safe:continue
   var flower:Node3D=FLOWERS.instantiate()
   add_child(flower)
   flower.global_position=Vector3(p.x,terrain.ground_y(p.x,p.y),p.y)
   flower.rotation.y=rng.randf_range(0.,TAU)
   flower.scale=Vector3.ONE*rng.randf_range(.32,.59)
   for mesh in flower.find_children("*","MeshInstance3D",true,false):
    mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for j in mesh.get_surface_override_material_count():
     var src:Material=mesh.mesh.surface_get_material(j)
     if src is BaseMaterial3D and src.albedo_texture and src.albedo_texture.resource_path.ends_with("/Flowers.png"):
      mesh.set_surface_override_material(j,material)

func grass_cards() -> ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 3:
  var dir:=Vector3.RIGHT.rotated(Vector3.UP,PI*float(i)/3.)
  var lean:=dir.cross(Vector3.UP)*.20
  for uv:Vector2 in [Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1),Vector2(0,0),Vector2(1,0)]:
   st.set_uv(uv)
   st.set_normal(Vector3.UP)
   st.add_vertex(dir*((uv.x-.5)*.88)+(Vector3.UP*.59+lean)*(1.-uv.y))
 return st.commit()
