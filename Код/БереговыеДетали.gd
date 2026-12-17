extends RefCounted
const LOGS=preload("res://Ресурсы игры/nature/log_stack.glb")
const DUNES=preload("res://Ресурсы игры/rocky_terrain_02_diff_1k.jpg")
const HAZE=preload("res://Код/БереговаяДымка.gdshader")
const ROCK=preload("res://Ресурсы игры/nature/rock_largeA.glb")

static func ground_grass(coast:Node,node:Node3D,land:Node,key:Vector2i):
 if key.x<1 or key.x>3:return
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rng=RandomNumberGenerator.new()
 rng.seed=84573+key.x*17+key.y*73
 var n:=0
 for i in 16:
  var cx=key.x*100.+5.+(i+rng.randf_range(.1,.8))*5.7
  var cz=coast.shoreline(cx)-rng.randf_range(3.,16.)
  if floori(cz/100.)!=key.y or (cx>179. and cx<215.) or cx<161.:continue
  if coast.route_distance(cx,cz)<4.0:continue
  var tawny=Color("#9a9761").lerp(Color("#62744a"),rng.randf())
  for j in rng.randi_range(10,21):
   var at=Vector3(cx+rng.randfn(0,1.3),0,cz+rng.randfn(0,.82))
   if coast.route_distance(at.x,at.z)<2.65:continue
   at.y=land.terrain_surface_y(at.x,at.z)-.04
   if at.y<coast.SEA+.32:continue
   var w=Vector3(.048,0,.032).rotated(Vector3.UP,rng.randf_range(-PI,PI))
   var v=Vector3(rng.randf_range(-.20,.20),rng.randf_range(.28,.65),rng.randf_range(-.19,.14))
   var mini_tip=at+v*.54-w*.66
   for p in [at-w,at+w,mini_tip,at+w,at+v,mini_tip]:
    st.set_color(tawny.lerp(Color("#515e36"),rng.randf()*.31))
    st.add_vertex(p)
    n+=1
 if key==Vector2i(2,1):
  # Deliberate foreground patches on both flanks of the path, outside its passable strip.
  for center:Vector2 in [Vector2(238.5,102.7),Vector2(241.2,104.1),Vector2(243.,105.8),Vector2(257.9,104.3),Vector2(261.,108.),Vector2(263.1,111.2),Vector2(268.1,113.),Vector2(270.6,109.5)]:
   for j in 35:
    var g=Vector2(center.x+rng.randfn(0,1.10),center.y+rng.randfn(0,.82))
    if coast.route_distance(g.x,g.y)<2.9:continue
    var y:float=land.terrain_surface_y(g.x,g.y)
    if y<coast.SEA+.32:continue
    var foot=Vector3(g.x,y-.04,g.y)
    var s=Vector3(rng.randf_range(-.29,.29),rng.randf_range(.27,.83),rng.randf_range(-.17,.23))
    var w=Vector3(.048,0,.033).rotated(Vector3.UP,rng.randf_range(-PI,PI))
    var tint=Color("#92875d").lerp(Color("#596d49"),rng.randf())
    for k in [foot-w,foot+w,foot+s*.55-w*.7,foot+w,foot+s,foot+s*.55-w*.7]:
     st.set_color(tint)
     st.add_vertex(k)
     n+=1
 if n==0:return
 st.generate_normals()
 var mesh=MeshInstance3D.new()
 mesh.name="Группы_береговых_трав"
 mesh.mesh=st.commit()
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.roughness=1.
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mesh.material_override=mat
 mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.add_child(mesh)

static func work_corner(coast:Node,node:Node3D,land:Node):
 var logs:Node3D=LOGS.instantiate()
 node.add_child(logs)
 var x=244.8
 var z=107.7
 var h:float=land.terrain_surface_y(x,z)
 logs.position=Vector3(x,h,z)
 logs.scale=Vector3(1.95,1.68,1.68)
 logs.rotation.y=.27
 var rack_x=255.9
 var rack_z=108.8
 var by:float=land.terrain_surface_y(rack_x,rack_z)
 var rack=Node3D.new()
 node.add_child(rack)
 rack.name="Сушило_рыбацкой_сети"
 rack.position=Vector3(rack_x,by,rack_z)
 rack.rotation.y=-.19
 coast.box(rack,"Стойка",Vector3(-1.22,.7,0),Vector3(.16,1.55,.17),coast.wood[3])
 coast.box(rack,"Стойка",Vector3(1.22,.7,0),Vector3(.16,1.55,.17),coast.wood[3])
 coast.box(rack,"Перекладина",Vector3(0,1.43,0),Vector3(2.84,.12,.12),coast.wood[2])
 var net=SurfaceTool.new()
 net.begin(Mesh.PRIMITIVE_LINES)
 for a in range(10):
  var y=.44+a*.095
  net.add_vertex(Vector3(-1.19,y,0.12))
  net.add_vertex(Vector3(1.19,y*.97,0.12))
 for b in range(22):
  var x2=-1.16+b*.11
  net.add_vertex(Vector3(x2,.43,0.11))
  net.add_vertex(Vector3(x2,1.34,.14))
 var m=MeshInstance3D.new()
 m.mesh=net.commit()
 m.material_override=coast.make_mat(Color("#6d654a"))
 rack.add_child(m)

static func seaward_view(coast:Node,node:Node3D):
 # These are actual near-shore shoals, not a reduction of the open-water geometry.
 var rock_mat=coast.make_mat(Color("#969289"))
 rock_mat.albedo_texture=DUNES
 rock_mat.uv1_triplanar=true
 var placements=[
  [Vector3(198,-.92,192),Vector3(20,15,14),.29],
  [Vector3(204,-1.03,188),Vector3(12,10,9),1.25],
  [Vector3(191,-1.03,195),Vector3(14,8,11),.85],
  [Vector3(214,-1.03,205),Vector3(9,8,8),2.71],
  [Vector3(215,-1.03,210),Vector3(8,6,9),.21],
  [Vector3(186,-1.16,229),Vector3(25,11,17),2.72],
  [Vector3(176,-1.13,234),Vector3(19,8,18),.71],
  [Vector3(198,-1.08,227),Vector3(12,6,12),2.21]]
 for r in placements:
  var q:Node3D=ROCK.instantiate()
  node.add_child(q)
  q.position=r[0]
  q.scale=r[1]
  q.rotation.y=float(r[2])
  for m:MeshInstance3D in q.find_children("*","MeshInstance3D",true,false):m.material_override=rock_mat
 # Faint low coastal haze is local to this view's loaded shore, no global environment edit.
 var haze=MeshInstance3D.new()
 var plane=QuadMesh.new()
 plane.size=Vector2(686,67)
 haze.mesh=plane
 haze.position=Vector3(215,29,317)
 haze.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mat=ShaderMaterial.new()
 mat.shader=HAZE
 haze.material_override=mat
 node.add_child(haze)
