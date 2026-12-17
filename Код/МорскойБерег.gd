extends Node3D
const OUTLINE=preload("res://Код/МорскойКонтур.gd")
const SEA:float=-.72
const PIER_X:float=250.0
const PIER_Y:float=1.04
const PIER_START:float=109.
const PIER_END:float=137.
const TRAIL=preload("res://Код/ДоскиБрода.gdshader")
const DETAILS=preload("res://Код/БереговыеДетали.gd")
const SEA_MATERIAL=preload("res://Код/Море.gdshader")
const SOURCE_ROCK=preload("res://Ресурсы игры/nature/rock_largeA.glb")
const SOURCE_SHRUB=preload("res://Ресурсы игры/nature/plant_bushLarge.glb")
const SOURCE_BIRCH=preload("res://Сцены/ЛесЗапад/Модели/birch-tree-1/scene.gltf")
const ROCK_TEXTURE=preload("res://Ресурсы игры/rocky_terrain_02_diff_1k.jpg")
const ROAD=[Vector2(196,-115),Vector2(204,-110),Vector2(211,-94),Vector2(210,-77),Vector2(213,-55),Vector2(227,-34),Vector2(240,-13),Vector2(248,9),Vector2(249,35),Vector2(246,55),Vector2(252,74),Vector2(251,91),Vector2(250,109)]
var sea_mat:ShaderMaterial
var wood:Array[Material]=[]
var stone:StandardMaterial3D
var shrub:StandardMaterial3D
var sail:StandardMaterial3D
static func legacy_shoreline(x:float)->float:
 return 116.+sin((x-250.)*.039)*8.+sin((x-250.)*.013)*10.+pow(1.-smoothstep(84.,162.,x),2.)*233.
# Used only to place the existing local strip of shoreline decor, not to classify general water.
static func shoreline(x:float)->float:
 var previous:=OUTLINE.signed_distance(x,-24.)
 for z in range(-20,601,4):
  var value:=OUTLINE.signed_distance(x,float(z))
  if previous<0. and value>=0.:return z-4.+4.*(-previous)/(value-previous)
  previous=value
 return legacy_shoreline(x)

static func sea_at(x:float,z:float)->bool:
 return OUTLINE.wet(x,z)

static func route_distance(x:float,z:float)->float:
 var d:float=120.0
 if x<184. or x>272. or z< -128. or z>123.:return d
 var p=Vector2(x,z)
 for k in range(ROAD.size()-1):
  var near=Geometry2D.get_closest_point_to_segment(p,ROAD[k],ROAD[k+1])
  d=minf(d,near.distance_to(p))
 return d
static func shape(base:float,x:float,z:float)->float:
 var signed:=OUTLINE.signed_distance(x,z)
 if signed>=0.:
  base=SEA-4.1*smoothstep(0.,18.,signed)-6.9*smoothstep(20.,100.,signed)
 elif signed>-22.:
  var dry:=SEA+minf(2.4,-signed*.22)
  base=lerpf(base,dry,smoothstep(-22.,-5.,signed))
 # Preserve the existing shoreline apron only where the derived outline itself remains dry.
 if signed<0. and absf(x-PIER_X)<6.6 and z>93. and z<114.:
  var apron=(1.-smoothstep(2.5,6.6,absf(x-PIER_X)))*smoothstep(93.,105.,z)*(1.-smoothstep(111.,119.,z))
  base=lerpf(base,PIER_Y,apron)
 if x>=192. and x<=272. and z>=-125. and z<=113.:
  var weight=(1.-smoothstep(5.5,12.5,route_distance(x,z)))*smoothstep(192.,201.,x)
  var ramp=1.03+1.4*(1.-smoothstep(-117.,-72.,z))+.31*sin((z-8.)*.041)*(1.-smoothstep(85.,106.,z))
  base=lerpf(base,ramp,weight)
 return base
func make_mat(color:Color)->StandardMaterial3D:
 var m=StandardMaterial3D.new()
 m.albedo_color=color
 m.roughness=.92
 return m
func load_materials():
 if sea_mat:return
 sea_mat=ShaderMaterial.new()
 sea_mat.shader=SEA_MATERIAL
 OUTLINE.bind(sea_mat)
 for c:Color in [Color("#6f5944"),Color("#7b6651"),Color("#79634a"),Color("#634f3f"),Color("#896f54")]:
  var m=ShaderMaterial.new()
  m.shader=TRAIL
  m.set_shader_parameter("tint",Vector3(c.r,c.g,c.b))
  wood.append(m)
 stone=make_mat(Color("#938375"))
 stone.albedo_texture=ROCK_TEXTURE
 stone.uv1_triplanar=true
 shrub=make_mat(Color("#596648"))
 sail=make_mat(Color("#b8aa87"))
 sail.cull_mode=BaseMaterial3D.CULL_DISABLED
func box(node:Node3D,label:String,p:Vector3,siz:Vector3,m:Material,solid:=false,bank:=0.):
 var o=MeshInstance3D.new()
 o.name=label
 var b=BoxMesh.new()
 b.size=siz
 o.mesh=b
 o.position=p
 o.rotation.x=bank
 o.material_override=m
 node.add_child(o)
 if solid:
  var body=StaticBody3D.new()
  o.add_child(body)
  var col=CollisionShape3D.new()
  var sh=BoxShape3D.new()
  sh.size=siz
  col.shape=sh
  body.add_child(col)
func pier_floor(pier:Node3D):
 # Overlap a shallow one-sided surface under the land approach. No box rim to catch the
 # capsule when it crosses back to land, even with a save/restored sub-pixel position.
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var zz=[PIER_START-4.,PIER_START,PIER_END]
 var yy=[PIER_Y-.027,PIER_Y-.01,PIER_Y-.01]
 for i in range(2):
  for q in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
   st.add_vertex(Vector3(PIER_X-1.64+q.x*3.28,lerpf(yy[i],yy[i+1],q.y),lerpf(zz[i],zz[i+1],q.y)))
 var floor_mesh=MeshInstance3D.new()
 floor_mesh.mesh=st.commit()
 pier.add_child(floor_mesh)
 floor_mesh.create_trimesh_collision()
 floor_mesh.hide() # Visibility of this collision helper does not affect its static body.
func make_pier(node:Node3D):
 var pier=Node3D.new()
 pier.name="СолёныйПричал"
 node.add_child(pier)
 var len=PIER_END-PIER_START
 box(pier,"Несущий_настил",Vector3(PIER_X,PIER_Y-.145,(PIER_START+PIER_END)*.5),Vector3(3.28,.27,len),wood[0])
 pier_floor(pier)
 for i in 68:
  var z=PIER_START+.21+i*(len-.35)/68.
  box(pier,"Доска_"+str(i),Vector3(PIER_X,PIER_Y-.011,z),Vector3(3.28+sin(i*4.11)*.09,.055,.401),wood[i%5])
 for j in 9:
  var z=PIER_START+.9+j*3.1
  for side in [-1,1]:
   box(pier,"Свая",Vector3(PIER_X+side*1.52,SEA-1.6,z),Vector3(.34,7.41,.33),wood[3])
  box(pier,"Подбалка",Vector3(PIER_X,PIER_Y-.39,z),Vector3(3.65,.23,.17),wood[3])
 for side in [-1,1]:
  box(pier,"Перила",Vector3(PIER_X+side*1.58,PIER_Y+.65,122.4),Vector3(.11,.10,25.9),wood[3],true)
 # Dock work stays outside the walkable 2.8 m strip.
 box(pier,"Швартовая_стойка_левая",Vector3(PIER_X-1.39,PIER_Y+.42,PIER_END-.62),Vector3(.23,.82,.24),wood[3])
 box(pier,"Швартовая_стойка_правая",Vector3(PIER_X+1.39,PIER_Y+.42,PIER_END-.62),Vector3(.23,.82,.24),wood[3])
 box(pier,"Упор_на_торце",Vector3(PIER_X,PIER_Y+.43,PIER_END-.21),Vector3(3.25,.84,.21),wood[1],true)
func decor(node:Node3D,land:Node,asset:PackedScene,x:float,z:float,scale_v:Vector3,yaw:float):
 if OUTLINE.signed_distance(x,z)>-.6:return
 var o:Node3D=asset.instantiate()
 node.add_child(o)
 o.position=Vector3(x,land.ground_y(x,z)-.06,z)
 o.scale=scale_v
 o.rotation.y=yaw
 if asset==SOURCE_BIRCH:return
 for q:MeshInstance3D in o.find_children("*","MeshInstance3D",true,false):
  q.material_override=stone if asset==SOURCE_ROCK else shrub
func shore_details(key:Vector2i,node:Node3D,land:Node):
 if key.x<1 or key.x>5:return
 var rng=RandomNumberGenerator.new()
 rng.seed=42139+key.x*7341
 for j in 9:
  var center_x=key.x*100.+5.+(j+rng.randf_range(.1,.89))*10.
  var center_z=shoreline(center_x)
  if floori(center_z/100.)!=key.y or absf(center_x-PIER_X)<10 or center_x<165.:continue
  # The river mouth has mudflats, not upright boulders on the water.
  if center_x>177. and center_x<215.:continue
  var x2=center_x+rng.randf_range(-4.,3.)
  var depth=rng.randf_range(-11.,-2.)
  for a in range(rng.randi_range(2,5)):
   var x=x2+rng.randf_range(-2.2,2.2)
   var z=center_z+depth+rng.randf_range(-2.5,3.8)
   var v=rng.randf_range(.68,2.6)
   decor(node,land,SOURCE_ROCK,x,z,Vector3(v*1.26,v*.89,v),rng.randf_range(-PI,PI))
  if j%3!=1:
   for b in 3:
    var x=x2+(b-1)*rng.randf_range(1.7,3.2)
    var z=center_z-rng.randf_range(14.,21.7)
    if route_distance(x,z)<4.:continue
    var v=rng.randf_range(2.,4.)
    decor(node,land,SOURCE_SHRUB,x,z,Vector3(v,v*.74,v),rng.randf_range(-PI,PI))
  if j%4==0:
   for b in 3:
    var x=x2+(b-1)*3.9
    var z=center_z-rng.randf_range(19.,28.)
    if route_distance(x,z)<4.:continue
    decor(node,land,SOURCE_BIRCH,x,z,Vector3.ONE*rng.randf_range(.58,.88),rng.randf_range(-PI,PI))
func sea_surface(key:Vector2i,node:Node3D,_land:Node):
 if not OUTLINE.maybe_chunk(key):return
 load_materials()
 var lo:=Vector2(key*100)
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for q in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
  var p:Vector2=lo+q*100.
  st.add_vertex(Vector3(p.x,SEA,p.y))
 st.generate_normals()
 st.index()
 var mesh:=MeshInstance3D.new()
 mesh.name="МорскаяВода"
 mesh.mesh=st.commit()
 mesh.material_override=sea_mat
 mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.add_child(mesh)

func boat(node:Node3D):
 var art=Node3D.new()
 art.name="Рыбацкая_лодка"
 art.position=Vector3(257,SEA+.13,130)
 art.rotation.y=-.23
 node.add_child(art)
 var hull=SurfaceTool.new()
 hull.begin(Mesh.PRIMITIVE_TRIANGLES)
 var seq=[Vector3(0,.64,-3.18),Vector3(1.02,.37,-1.69),Vector3(1.06,.32,.88),Vector3(.57,.40,2.58),Vector3(0,.57,3.12),Vector3(-.57,.40,2.58),Vector3(-1.06,.32,.88),Vector3(-1.02,.37,-1.69)]
 for j in seq.size():
  var a:Vector3=seq[j]
  var b:Vector3=seq[(j+1)%seq.size()]
  var c=Vector3(a.x*.55,-.29,a.z*.82)
  var d=Vector3(b.x*.55,-.29,b.z*.82)
  for v in [a,c,b,b,c,d,Vector3(0,.08,0),a,b]:hull.add_vertex(v)
 hull.generate_normals()
 var o=MeshInstance3D.new()
 o.mesh=hull.commit()
 var tar=make_mat(Color("#49362a"))
 tar.cull_mode=BaseMaterial3D.CULL_DISABLED
 o.material_override=tar
 art.add_child(o)
 for j in 3:box(art,"Поперечина",Vector3(0,.24,-1.65+j*1.53),Vector3(1.54,.12,.19),wood[2])
 box(art,"Мачта",Vector3(0,1.9,-.36),Vector3(.11,3.58,.11),wood[0])
 box(art,"Рея",Vector3(.01,2.67,-.39),Vector3(1.45,.09,.09),wood[2],false,.13)
 var flag=SurfaceTool.new()
 flag.begin(Mesh.PRIMITIVE_TRIANGLES)
 for p in [Vector3(-.64,2.60,-.41),Vector3(.70,2.74,-.41),Vector3(.10,1.31,-.24),Vector3(-.64,2.60,-.41),Vector3(.10,1.31,-.24),Vector3(-.60,1.39,-.40)]:
  flag.add_vertex(p)
 flag.generate_normals()
 var v=MeshInstance3D.new()
 v.mesh=flag.commit()
 v.material_override=sail
 art.add_child(v)
func add_chunk(key:Vector2i,p:Node3D,land:Node):
 sea_surface(key,p,land)
 if key.x<0 or key.y<0:return
 load_materials()
 shore_details(key,p,land)
 DETAILS.ground_grass(self,p,land,key)
 if key==Vector2i(2,1):
  make_pier(p)
  boat(p)
  DETAILS.work_corner(self,p,land)
  DETAILS.seaward_view(self,p)
