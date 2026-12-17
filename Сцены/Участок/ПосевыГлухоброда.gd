extends Node3D
## Локальный декор полей; без коллизий, механик и записи в сохранение.
const PLOTS := [Vector4(89.3,-222.5,7.5,3.8),Vector4(89.9,-206.5,6.6,4.0)]

func _ready() -> void:
 _place.call_deferred()

func _material() -> StandardMaterial3D:
 var m := StandardMaterial3D.new()
 m.vertex_color_use_as_albedo = true
 m.cull_mode = BaseMaterial3D.CULL_DISABLED
 m.roughness = 1.
 return m

func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tint:Color) -> void:
 st.set_color(tint)
 for p in [a,b,c]:
  st.add_vertex(p)

func _clump(rng:RandomNumberGenerator) -> ArrayMesh:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 9:
  var a := float(i)*2.39996
  var radial := Vector3(cos(a),0,sin(a))
  var side := Vector3(-radial.z,0,radial.x)
  var p := radial*rng.randf_range(.035,.14)
  var b := p+radial*rng.randf_range(.07,.20)+Vector3.UP*rng.randf_range(.30,.60)
  var top := b+Vector3.UP*.15+radial*.018
  _tri(st,p-side*.018,p+side*.018,b,Color("#9a8b46"))
  _tri(st,p-radial*.015,p+radial*.015,b,Color("#8d783d"))
  var olive := Color("#6f733b")
  _tri(st,p+Vector3.UP*.13,p+radial*.23+Vector3.UP*.23,b-Vector3.UP*.16,olive)
  var ochre := Color("#a57f33").lerp(Color("#d0ab50"),rng.randf())
  for angle in [side,radial]:
   _tri(st,b-Vector3.UP*.033,b-angle*.061+Vector3.UP*.029,top,ochre)
   _tri(st,top,b+angle*.061+Vector3.UP*.029,b-Vector3.UP*.033,ochre)
 st.generate_normals()
 st.set_material(_material())
 return st.commit()

func _edge(p:Vector2,salt:float) -> float:
 return pow(pow(absf(p.x),5.)+pow(absf(p.y),5.),.20)+.025*sin(p.y*8.6+salt)+.035*sin(p.x*7.1-salt)+.09*(p.x+p.y)

func _land(terrain:Node,x:float,z:float) -> Vector3:
 return Vector3(x,float(terrain.terrain_surface_y(x,z)),z)-global_position

func _plot(terrain:Node,plot:Vector4,n:int) -> void:
 var rng := RandomNumberGenerator.new()
 rng.seed = 12371+n*4799
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var theta := -.095 if n==0 else .13
 var center := Vector2(plot.x,plot.y)
 var ext := Vector2(plot.z,plot.w)
 var trs:Array[Transform3D]=[]
 for j in range(-9,9):
  for i in range(-19,19):
   var u := Vector2(i*.43,j*.50)
   var soil := Color("#6a5137").lerp(Color("#765b3b"),.32+.22*cos(float(j)*1.6)+rng.randf()*.18)
   var perimeter:Array[Vector2]=[u,u+Vector2(.43,0),u+Vector2(.43,.5),u+Vector2(0,.5)]
   var clipped:Array[Vector2]=[]
   for edge in 4:
    var a:=perimeter[edge]
    var b:=perimeter[(edge+1)%4]
    var da:=_edge(a/ext,float(n)+.8)-1.
    var db:=_edge(b/ext,float(n)+.8)-1.
    if da<=0.:clipped.append(a)
    if (da>0.)!=(db>0.):clipped.append(a.lerp(b,da/(da-db)))
   var corners:Array[Vector3]=[]
   for v in clipped:
    var p := center+v.rotated(theta)
    corners.append(_land(terrain,p.x,p.y)+Vector3.UP*.032)
   for k in range(1,corners.size()-1):
    _tri(st,corners[0],corners[k],corners[k+1],soil)
   if _edge((u+Vector2(.20,.24))/ext,float(n)+.8)<.96 and rng.randf()<(.99 if j%2==0 else .46):
    var at := center+(u+Vector2(rng.randf_range(.10,.34),rng.randf_range(.09,.34))).rotated(theta)
    var scale_v := rng.randf_range(.92,1.43)
    trs.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled(Vector3(scale_v,scale_v,scale_v)),_land(terrain,at.x,at.y)+Vector3.UP*.035))
 st.generate_normals()
 st.set_material(_material())
 var soil_node := MeshInstance3D.new()
 soil_node.name = "Межа%d"%n
 soil_node.mesh=st.commit()
 soil_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(soil_node)
 var batch := MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.mesh=_clump(rng)
 batch.instance_count=trs.size()
 for i in trs.size():batch.set_instance_transform(i,trs[i])
 var field := MultiMeshInstance3D.new()
 field.name="Колосья%d"%n
 field.multimesh=batch
 field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(field)

func _place() -> void:
 if not is_inside_tree() or is_queued_for_deletion():return
 var terrain := get_parent().get_parent().get_parent()
 if not terrain.has_method("terrain_surface_y"):return
 for i in PLOTS.size():_plot(terrain,PLOTS[i],i)
