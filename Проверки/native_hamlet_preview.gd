extends SceneTree
# Diagnostic only: reads the CC0 author's coordinates, with existing game models.
var world:=Node3D.new()
var issues:=0
var house_count:=0
var road_ribbons:Array[PackedVector2Array]=[]
var boxes:Array[Rect2]=[]
var ground_paint:StandardMaterial3D
var road_paint:StandardMaterial3D
var plaza_paint:StandardMaterial3D
const HOME=["H03","H04","H05","H06","H07","H08","H09"]
func _initialize():run.call_deferred()
func point(p:Array)->Vector2:return Vector2(float(p[0])-70.,float(p[1])-78.)
func pos(p:Vector2,y:float=0.)->Vector3:return Vector3(p.x,y,p.y)
func material(path:String,uv:Vector3)->StandardMaterial3D:
 var m=StandardMaterial3D.new()
 m.albedo_texture=load("res://Ресурсы игры/"+path)
 m.uv1_scale=uv
 return m
func mesh(m:Mesh,p:Vector3,mat:Material)->Node3D:
 var o=MeshInstance3D.new();o.mesh=m;o.position=p;o.material_override=mat
 world.add_child(o)
 return o
func asset(path:String,p:Vector2,scale:float,heading:float=0.)->Node3D:
 var s=load("res://"+path)
 if not s is PackedScene:
  issues+=1
  return null
 var n:Node3D=s.instantiate()
 n.position=pos(p)
 n.rotation.y=heading
 n.scale=Vector3.ONE*scale
 world.add_child(n)
 return n
func ribbon(points:PackedVector2Array,width:float)->void:
 var m=SurfaceTool.new()
 m.begin(Mesh.PRIMITIVE_TRIANGLES)
 var dist:=0.
 for j in range(1,points.size()):
  var a:=points[j-1];var b:=points[j]
  var sideways:=(b-a).orthogonal().normalized()*width*.5
  var next:=dist+a.distance_to(b)
  for v in [[a+sideways,Vector2(0,dist)],[a-sideways,Vector2(1,dist)],[b-sideways,Vector2(1,next)],[a+sideways,Vector2(0,dist)],[b-sideways,Vector2(1,next)],[b+sideways,Vector2(0,next)]]:
   m.set_normal(Vector3.UP);m.set_uv(v[1]*.45);m.add_vertex(pos(v[0],.035))
  dist=next
 mesh(m.commit(),Vector3.ZERO,road_paint)
func run():
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://Проверки/hamlet_cc0_layout.json"))
 root.add_child(world)
 ground_paint=material("aerial_grass_rock_diff_1k.jpg",Vector3(32,32,1))
 road_paint=material("dirt_floor_diff_1k.jpg",Vector3.ONE);road_paint.cull_mode=BaseMaterial3D.CULL_DISABLED
 plaza_paint=material("cobblestone_floor_01_diff_1k.jpg",Vector3(7,7,1))
 var land=PlaneMesh.new();land.size=Vector2(205,245)
 mesh(land,Vector3.ZERO,ground_paint)
 for r in data.roads:
  var curve=Curve2D.new()
  var line:=PackedVector2Array()
  for a in r.points:line.append(point(a))
  for j in line.size():
   var arm:Vector2=(line[mini(j+1,line.size()-1)]-line[maxi(0,j-1)])*.13
   curve.add_point(line[j],-arm,arm)
  curve.bake_interval=.75
  var p=curve.get_baked_points()
  road_ribbons.append(p)
  ribbon(p,float(r.width))
 for a in data.areas:
  var pad=CylinderMesh.new();pad.top_radius=1.;pad.bottom_radius=1.;pad.height=.032;pad.radial_segments=40
  var ground_node=mesh(pad,pos(point(a.centre),.018),plaza_paint if a.surface=="cobble" else road_paint)
  ground_node.scale=Vector3(a.radius[0],1.,a.radius[1])
 for j in data.buildings.size():
  var row=data.buildings[j]
  var p:=point(row.at);var facing:=point(row.face)-p
  var root_name:String=HOME[j%HOME.size()]
  if row.id=="inn":root_name="H01"
  elif row.id=="captains_post":root_name="H02"
  var o=asset("Сцены/"+root_name+".tscn",p,1.20 if row.id=="inn" else .85,atan2(facing.x,facing.y))
  if o:
   house_count+=1
   var dims=Vector2(10.,7.) if row.id=="inn" else Vector2(5.5,5.5)
   boxes.append(Rect2(p-dims*.5,dims))
 for row in data.props:
  var path:=""
  if row.piece.begins_with("Market"):path="Ресурсы игры/fantasy-town/stall.glb"
  elif row.piece=="Prop_Well":path="Сцены/Колодец.tscn"
  elif row.piece=="Prop_Cart":path="Ресурсы игры/MegaKit/Prop_Wagon.gltf"
  elif row.piece=="Prop_Crates":path="Ресурсы игры/Долина/Crate_Wooden.gltf"
  elif row.piece=="Prop_Woodpile":path="Ресурсы игры/nature/log_stack.glb"
  elif row.piece=="Prop_Signpost":path="Ресурсы игры/nature/sign.glb"
  if not path.is_empty():
   var p:=point(row.at);var facing:=point(row.get("face",row.at))-p
   asset(path,p,1.4,atan2(facing.x,facing.y))
 for row in data.gardens:
  var patch=PlaneMesh.new();patch.size=Vector2(5.,2.)
  var p:=point(row.at)
  for i in 2:
   mesh(patch,pos(p+Vector2(0.,2.8*i),.04),road_paint)
 for j in data.trees.size():asset("Ресурсы игры/Долина/CommonTree_%d.gltf"%(j%3+1),point(data.trees[j].at),1.)
 for path in road_ribbons:
  for p in path:
   for b in boxes:
    if b.has_point(p):
     issues+=1
     print("HAMLET road-centre intersects approx building footprint ",p)
     break
 var daylight=DirectionalLight3D.new();daylight.rotation_degrees=Vector3(-53,-32,0);daylight.shadow_enabled=true;daylight.light_energy=.78;world.add_child(daylight)
 var env=Environment.new();env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color(.62,.67,.78);env.ambient_light_energy=.51
 var cam=Camera3D.new();cam.environment=env;world.add_child(cam);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=85.;cam.position=Vector3(0,77,64);cam.look_at(Vector3.ZERO);cam.make_current()
 if DisplayServer.get_name()!="headless" and not OS.get_environment("HAMLET_SHOTS").is_empty():
  for i in 6:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_environment("HAMLET_SHOTS").path_join("Hamlet CC0 — раскладка с нашими моделями.png"))
  cam.position=Vector3(0,15,12);cam.look_at(Vector3.ZERO);cam.size=31.
  for i in 4:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_environment("HAMLET_SHOTS").path_join("Hamlet CC0 — центральная площадь.png"))
 print("HAMLET houses=",house_count," ribbons=",road_ribbons.size()," flagged=",issues)
 quit(0 if house_count==15 and road_ribbons.size()==6 and issues==0 else 1)
