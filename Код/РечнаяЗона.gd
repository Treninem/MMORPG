extends Node3D
const LEVEL=-.74
const BRIDGE=-124.
var connects_sea=false
const ROCK=preload("res://Ресурсы игры/nature/rock_largeA.glb")
const SHRUB=preload("res://Ресурсы игры/nature/plant_bushLarge.glb")
const BIRCH_PATH="res://Сцены/ЛесЗапад/Модели/birch-tree-1/scene.gltf"
var _birch:PackedScene
const WILLOW=preload("res://Ресурсы игры/nature/tree_tall.glb")
const WOOD=preload("res://Код/ДоскиБрода.gdshader")
const WATER=preload("res://Код/Река.gdshader")
const STONE=preload("res://Ресурсы игры/rocky_terrain_02_diff_1k.jpg")
static func center(z:float)->float:
 return 156.+sin((z+124.)*.051)*7.+sin((z+124.)*.021)*9.+smoothstep(-52.,10.,z)*25.
static func width(z:float,sea:=false)->float:
 return (8.5+2.4*sin((z+120.)*.076)+1.4*cos(z*.16)+smoothstep(-59.,25.,z)*37.)*(.25+.75*smoothstep(-300.,-235.,z))*(1.-smoothstep(107. if sea else 42.,126. if sea else 90.,z))
static func terrain_blend(base:float,x:float,z:float,sea:=false)->float:
 if z< -302. or z>(126. if sea else 90.) or x<115. or x>265.:return base
 var w=width(z,sea)
 if w<.24:return base
 var side=absf(x-center(z))
 var blend=(1.-smoothstep(w+4.5,w+14.,side))*smoothstep(-302.,-274.,z)*(1.-smoothstep(105. if sea else 60.,126. if sea else 90.,z))
 var profile=LEVEL-2.15+3.46*smoothstep(w*.13,w+4.6,side)
 if sea and z>70.:profile=minf(base,profile) if base<LEVEL else profile
 var natural=lerpf(base,profile,blend)
 var near_bridge=1.-smoothstep(3.,7.,absf(z-BRIDGE))
 if x<=146.:
  var west=smoothstep(129.,139.,x)*(1.-smoothstep(141.,147.,x))
  natural=lerpf(natural,1.02,west*near_bridge)
 if x>=167.:
  var east=smoothstep(165.,173.,x)*(1.-smoothstep(174.,192.,x))
  natural=lerpf(natural,1.02,east*near_bridge)
 return natural
var _wood:Array[Material]=[]
var _stone:StandardMaterial3D
var _leaf:StandardMaterial3D
var _leaf_shade:StandardMaterial3D
var _bark:StandardMaterial3D
func mat(color:Color)->StandardMaterial3D:
 var m=StandardMaterial3D.new()
 m.albedo_color=color
 m.roughness=.93
 return m
func wood(color:Color)->ShaderMaterial:
 var m=ShaderMaterial.new()
 m.shader=WOOD
 m.set_shader_parameter("tint",Vector3(color.r,color.g,color.b))
 return m
func box(node:Node3D,label:String,p:Vector3,s:Vector3,m:Material,solid:=false,twist:=0.0):
 var v=MeshInstance3D.new()
 v.name=label
 v.position=p
 v.rotation.z=twist
 var b=BoxMesh.new()
 b.size=s
 v.mesh=b
 v.material_override=m
 node.add_child(v)
 if solid:
  var body=StaticBody3D.new()
  v.add_child(body)
  var col=CollisionShape3D.new()
  var sh=BoxShape3D.new()
  sh.size=s
  col.shape=sh
  body.add_child(col)
func crossing(node:Node3D):
 var yz=1.05
 # Continuous solid 3.8 m deck; top of visual boards and the collision match.
 box(node,"Мост_настил",Vector3(156,yz-.15,BRIDGE),Vector3(29.6,.24,3.8),_wood[0],true)
 for i in 74:
  var h=.07+sin(i*1.41)*.018
  box(node,"Доска_"+str(i),Vector3(141.39+i*.40,yz-.006,BRIDGE),Vector3(.391,h,3.8+sin(i*5.13)*.11),_wood[i%_wood.size()])
 for side in [-1,1]:
  var zs=BRIDGE+side*1.82
  box(node,"Балка",Vector3(156,yz-.28,zs),Vector3(29.9,.26,.23),_wood[3])
  box(node,"Перила",Vector3(156,yz+.83,zs),Vector3(29.7,.12,.13),_wood[1])
  box(node,"Нижние_перила",Vector3(156,yz+.42,zs),Vector3(29.7,.09,.09),_wood[2],true)
  for j in 9:
   box(node,"Столб",Vector3(141.35+j*3.67,yz+.43,zs),Vector3(.18,1.03,.22),_wood[2])
  for x in [142.,147.,153.,159.,165.,170.]:
   box(node,"Опора",Vector3(x,-.61,zs*.9998),Vector3(.43,3.0,.38),_wood[3])
func surface(from_z:float,to_z:float,node:Node3D,land:Node):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var samples=ceili((to_z-from_z)/1.5)
 for j in samples:
  var z0=lerpf(from_z,to_z,float(j)/samples)
  var z1=lerpf(from_z,to_z,float(j+1)/samples)
  for i in 18:
   for q in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
    var u=(i+q.x)/18.
    var z=lerpf(z0,z1,q.y)
    var x=center(z)+(u*2.-1.)*(width(z,connects_sea)+3.6)
    st.set_uv(Vector2(u,maxf(0.,LEVEL-land.ground_y(x,z))))
    st.add_vertex(Vector3(x,LEVEL,z))
 st.generate_normals()
 st.index()
 var obj=MeshInstance3D.new()
 obj.name="Русло"
 obj.mesh=st.commit()
 var m=ShaderMaterial.new()
 m.shader=WATER
 m.set_shader_parameter("mouth",connects_sea)
 if connects_sea:land.sea.OUTLINE.bind(m)
 obj.material_override=m
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.add_child(obj)
func cover(node:Node3D,land:Node,x:float,z:float,asset:PackedScene,rng:RandomNumberGenerator,mult:=1.0):
 var part:Node3D=asset.instantiate()
 node.add_child(part)
 part.position=Vector3(x,land.ground_y(x,z)-.06,z)
 part.rotation.y=rng.randf_range(-PI,PI)
 part.scale=Vector3.ONE*rng.randf_range(.70,1.16)*mult
 if asset==WILLOW:part.scale*=Vector3(1.44,.95,1.32)
 for mesh in part.find_children("*","MeshInstance3D",true,false):
  if asset==ROCK:
   mesh.material_override=_stone
  elif asset==SHRUB:
   mesh.material_override=_leaf_shade if rng.randf()<.58 else _leaf
  elif asset==WILLOW:
   if mesh.mesh.get_surface_count()>=2:
    mesh.set_surface_override_material(0,_leaf)
    mesh.set_surface_override_material(1,_bark)

func reeds(node:Node3D,land:Node,x:float,z:float,rng:RandomNumberGenerator,st:SurfaceTool):
 for i in rng.randi_range(10,17):
  var at=Vector3(x+rng.randf_range(-.52,.52),0,z+rng.randf_range(-.48,.48))
  at.y=land.ground_y(at.x,at.z)
  if at.y<LEVEL-.08:continue
  var tip=at+Vector3(rng.randf_range(-.26,.26),rng.randf_range(.43,1.13),rng.randf_range(-.18,.18))
  var lean=Vector3(rng.randf_range(-.1,.1),.29,rng.randf_range(-.1,.1))
  var width_v=Vector3(.034,0,.026).rotated(Vector3.UP,rng.randf_range(-PI,PI))
  var tint=Color(.36,.38,.16).lerp(Color(.20,.24,.14),rng.randf())
  for p in [at-width_v,at+width_v,tip,at-width_v,tip,at+lean-width_v]:
   st.set_color(tint)
   st.add_vertex(p)
func add_chunk(key:Vector2i,node:Node3D,land:Node):
 if key.x!=1 or key.y< -3 or key.y>(1 if connects_sea else 0):return
 var z_start=maxf(-300.,key.y*100.)
 var z_end=minf(122. if connects_sea else 84.,key.y*100.+100.)
 var panel=Node3D.new()
 panel.name="Речная_зона"
 node.add_child(panel)
 if _birch==null and ResourceLoader.exists(BIRCH_PATH):_birch=load(BIRCH_PATH)
 _wood.assign([wood(Color("#67533d")),wood(Color("#806e57")),wood(Color("#7a624b")),wood(Color("#5b4534")),wood(Color("#8c7659"))])
 _stone=mat(Color("#847a66"))
 _leaf=mat(Color("#4b6034"))
 _leaf_shade=mat(Color("#414f2b"))
 _bark=mat(Color("#524435"))
 _stone.albedo_texture=STONE
 _stone.uv1_triplanar=true
 surface(z_start,z_end,panel,land)
 if key.y==-2:crossing(panel)
 var rng=RandomNumberGenerator.new()
 rng.seed=8133+key.y
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for side in [-1,1]:
  for j in 13:
   var z=lerpf(z_start+2.,z_end-2.,(j+rng.randf_range(.07,.94))/13.)
   if absf(z-BRIDGE)<5.9 or width(z,connects_sea)<3. or (connects_sea and z>84.):continue
   var shore=center(z)+side*(width(z,connects_sea)+3.0)
   var pocket=j%4!=3
   if pocket:
    for k in rng.randi_range(2,4):
     var edge=shore+side*rng.randf_range(-1.6,2.1)
     cover(panel,land,edge,z+rng.randf_range(-2.2,2.2),ROCK,rng,rng.randf_range(.62,2.0))
     reeds(panel,land,edge+side*.8,z+rng.randf_range(-2.2,2.2),rng,st)
   if pocket and (j+side)%3==0:
    for k in 3:
     var z2=z+(k-1)*3.5+rng.randf_range(-1.3,1.3)
     if absf(z2-BRIDGE)<7.1:continue
     var bank=center(z2)+side*(width(z2,connects_sea)+5.7+rng.randf_range(.2,3.8))
     cover(panel,land,bank,z2,_birch if _birch else WILLOW,rng,rng.randf_range(.62,.86) if _birch else rng.randf_range(2.4,3.8))
     cover(panel,land,bank-side*rng.randf_range(1.0,2.4),z2+1.,SHRUB,rng,rng.randf_range(2.5,4.4))
   elif pocket:
    for k in 2:
     cover(panel,land,shore+side*(4.4+k*1.21),z+(k-.6)*2.1,SHRUB,rng,rng.randf_range(2.4,3.8))
 st.generate_normals()
 var grass=MeshInstance3D.new()
 grass.mesh=st.commit()
 var gm=mat(Color.WHITE)
 gm.vertex_color_use_as_albedo=true
 gm.cull_mode=BaseMaterial3D.CULL_DISABLED
 grass.material_override=gm
 panel.add_child(grass)
