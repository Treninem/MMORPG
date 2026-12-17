extends Node3D
# First extension around the agreed Glukhobrod development anchor; do not move authored scenes.
const MAP_CENTER:=Vector2(35.,-145.)
@export var cells=5500
@export var meters=1
@export var chunk=100
var active={}
var crypt=false
var mine=null
var relief=preload("res://Ресурсы игры/aerial_grass_rock_disp_1k.jpg").get_image()
var roads=[]
var rivers_enabled=true
var sea_enabled=true
var sea=preload("res://Код/МорскойБерег.gd").new()
var rivers=preload("res://Код/РечнаяЗона.gd").new()
var tiles={}
var last=Vector2i(999,999)
const STREAM_AHEAD:=22.
const STREAM_INTERVAL_US:=35000
var stream_wanted:Dictionary={}
var stream_pending:Array[Vector2i]=[]
var stream_requests:Dictionary={}
var stream_edge:=Vector2i(9,9)
var stream_view_tiles:Dictionary={}
var stream_build_at:=0
var height_cache:Dictionary={}
var use_height_cache:=false
var terrain_mat=ShaderMaterial.new()
static var cached_road_svg=""
static var cached_road_mask:ImageTexture
static var cached_road_rect=Rect2()
func _ready():
 rivers_enabled=not get_tree().get_meta("water_preview_off",false)
 add_child(rivers)
 sea_enabled=not get_tree().get_meta("sea_preview_off",false)
 rivers.connects_sea=sea_enabled
 add_child(sea)
 terrain_mat.shader=preload("res://Код/Тропа.gdshader")
 terrain_mat.set_shader_parameter("river",rivers_enabled and not crypt)
 terrain_mat.set_shader_parameter("sea",sea_enabled and not crypt)
 if sea_enabled and not crypt:sea.OUTLINE.bind(terrain_mat)
 for k in ["grass","paving","dirt","rock"]:
  var names={"grass":"aerial_grass_rock","paving":"cobblestone_floor_01","dirt":"dirt_floor","rock":"rocky_terrain_02"}
  terrain_mat.set_shader_parameter(k,load("res://Ресурсы игры/"+names[k]+"_diff_1k.jpg"))
 terrain_mat.set_shader_parameter("crypt",crypt)
 if crypt:
  underground()
  return
 var content=FileAccess.get_file_as_string("res://Код/Дороги.json")
 var data=JSON.parse_string(content)
 if not data is Array:return
 var low=Vector2(INF,INF)
 var high=Vector2(-INF,-INF)
 var soil=""
 var stone=""
 for row in data:
  var curve=Curve2D.new()
  var points=[]
  for t in row[1]:
   var point=Vector2(t[0],t[1])
   points.append(point)
   low=low.min(point)
   high=high.max(point)
  if points.size()<2:continue
  var svg_path="M %f %f"%[points[0].x,points[0].y]
  var last_arm=Vector2.ZERO
  for i in points.size():
   var arm=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)])*.12
   curve.add_point(points[i],-arm,arm)
   if i>0:
    var start=points[i-1]+last_arm
    var end=points[i]-arm
    svg_path+=" C %f %f %f %f %f %f"%[start.x,start.y,end.x,end.y,points[i].x,points[i].y]
   last_arm=arm
  curve.bake_interval=.75
  roads.append([row[0],curve.get_baked_points()])
  var element='<path d="%s" stroke-width="%f"/>'%[svg_path,float(row[0])+.36]
  if is_equal_approx(float(row[0]),5.):stone+=element
  else:soil+=element
 if roads.is_empty():return
 if content!=cached_road_svg:
  low=(low-Vector2.ONE*8.).floor()
  high=(high+Vector2.ONE*8.).ceil()
  var size=high-low
  var density=minf(4.,2048./maxf(size.x,size.y))
  var svg='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%f %f %f %f" preserveAspectRatio="none"><rect x="%f" y="%f" width="%f" height="%f" fill="black"/><g fill="none" stroke-linecap="round" stroke-linejoin="round"><g stroke="#ff0000">%s</g><g stroke="#ffff00">%s</g></g></svg>'%[ceili(size.x*density),ceili(size.y*density),low.x,low.y,size.x,size.y,low.x,low.y,size.x,size.y,soil,stone]
  var map=Image.new()
  if map.load_svg_from_string(svg)!=OK:return
  map.generate_mipmaps()
  cached_road_mask=ImageTexture.create_from_image(map)
  cached_road_rect=Rect2(low,size)
  cached_road_svg=content
 terrain_mat.set_shader_parameter("has_road_mask",true)
 terrain_mat.set_shader_parameter("road_mask",cached_road_mask)
 terrain_mat.set_shader_parameter("road_origin",cached_road_rect.position)
 terrain_mat.set_shader_parameter("road_size",cached_road_rect.size)

func height(x,z):
 if mine!=null:return 0.
 if crypt:return clampf((z-7)/3.,-2,0)+clampf((z+40)*2./9.,-2,0)
 var weight=smoothstep(0.,70.,maxf(maxf(-240-x,x-130),maxf(-340-z,z-70)))
 var i=abs(posmod(roundi(x/2.5)+512,2046)-1023)
 var j=abs(posmod(roundi(z/2.5)+512,2046)-1023)
 var outer=(relief.get_pixel(i,j).r-.5)*12
 # Keep the village plateau and the initial arrival safe, blend the hills outside.
 var p=Vector2(x,z)
 var cover=smoothstep(8.,25.,p.length())*smoothstep(42.,68.,p.distance_to(Vector2(43,-185)))
 var rolling=(sin(x*.037+z*.014)*1.25+cos(z*.067-x*.011)*.8+sin((x-z)*.072)*.35)
 var base=lerpf(rolling*cover,outer,weight)
 var shaped=sea.shape(base,x,z) if sea_enabled else base
 return rivers.terrain_blend(shaped,x,z,rivers.connects_sea) if rivers_enabled else shaped

func ground_y(x:float,z:float) -> float:
 var y=terrain_surface_y(x,z)
 if not crypt and sea_enabled and absf(x-sea.PIER_X)<1.56 and z>sea.PIER_START+.22 and z<sea.PIER_END-.38:
  # Resume on the load-bearing deck rather than the seabed after saving at the pier.
  return maxf(y,sea.PIER_Y-.01)
 return y
func terrain_surface_y(x:float,z:float) -> float:
 if crypt:return height(x,z)
 # Sample the same two triangles as the visible and collision terrain.
 var xx=floorf(x/5.)*5.
 var zz=floorf(z/5.)*5.
 var u=(x-xx)/5.
 var v=(z-zz)/5.
 var low=height(xx,zz)
 var high=height(xx+5.,zz+5.)
 if u>=v:
  return low*(1.-u)+height(xx+5.,zz)*(u-v)+high*v
 return low*(1.-v)+height(xx,zz+5.)*(v-u)+high*u
const WALK_WATER_DEPTH:=.48
# Bounds follow the actual solid bridge and pier decks; they do not fill the riverbed.
const RIVER_BRIDGE_DECK:=Rect2(Vector2(141.25,-125.72),Vector2(29.50,3.44))

func water_surface(point:Vector2)->float:
 if crypt:return -INF
 var x:=point.x
 var z:=point.y
 if rivers_enabled and RIVER_BRIDGE_DECK.has_point(point):return -INF
 if sea_enabled and absf(x-sea.PIER_X)<1.55 and z>=sea.PIER_START-3.85 and z<=sea.PIER_END-.15:return -INF
 var top:float=-INF
 if rivers_enabled and x>=112. and x<=265. and z>=-300. and z<=(122. if rivers.connects_sea else 84.):
  if absf(x-rivers.center(z))<=rivers.width(z,rivers.connects_sea)+3.6:top=rivers.LEVEL
 if sea_enabled and z>=sea.OUTLINE.LOWER.y and z<=sea.OUTLINE.UPPER.y and x>=sea.OUTLINE.LOWER.x and x<=sea.OUTLINE.UPPER.x and sea.sea_at(x,z):
  top=maxf(top,sea.SEA)
 return top

func water_depth(point:Vector2)->float:
 var top:=water_surface(point)
 return 0. if is_inf(top) else maxf(0.,top-terrain_surface_y(point.x,point.y))

func walkable_water(point:Vector2)->bool:
 return water_depth(point)<=WALK_WATER_DEPTH

func walkable_water_segment(a:Vector2,b:Vector2)->bool:
 if crypt:return true
 var count:=maxi(1,ceili(a.distance_to(b)/.7))
 for i in range(1,count+1):
  if not walkable_water(a.lerp(b,float(i)/float(count))):return false
 return true

func safe_walk_start(start:Vector3)->Vector3:
 var here:=Vector2(start.x,start.z)
 if walkable_water(here):return start
 var bounds:=exterior_bounds(.35)
 # Older saves can start on the riverbed. Recover to a nearby dry bank rather than trapping the hero.
 for step in [2.,4.,6.,8.,12.,16.,22.,30.,44.,64.,96.,144.,216.]:
  for direction in 24:
   var p:=here+Vector2.from_angle(float(direction)*TAU/24.)*float(step)
   if bounds.has_point(p) and water_depth(p)<=.06:
    return Vector3(p.x,ground_y(p.x,p.y)+.02,p.y)
 return Vector3.ZERO

func index(v):
 return Vector2i(floori(v.x/chunk),floori(v.z/chunk))
func exterior_bounds(inset:=0.)->Rect2:
 var half:=Vector2.ONE*float(cells)*.5
 return Rect2(MAP_CENTER-half,half*2.).grow(-inset)
func chunk_in_exterior(key:Vector2i)->bool:
 return exterior_bounds().intersects(Rect2(Vector2(key)*chunk,Vector2.ONE*chunk))
func update(pos,camera_focus:=Vector3.INF,camera_visible:=Vector3.INF):
 if crypt:return
 var center:Vector2i=index(pos)
 var local:Vector2=Vector2(pos.x,pos.z)-Vector2(center)*chunk
 var edge:=Vector2i(-1 if local.x<STREAM_AHEAD else 1 if local.x>chunk-STREAM_AHEAD else 0,
  -1 if local.y<STREAM_AHEAD else 1 if local.y>chunk-STREAM_AHEAD else 0)
 var initial:bool=last==Vector2i(999,999)
 var requested_view:Dictionary={}
 for target:Vector3 in [camera_focus,camera_visible]:
  if not target.is_finite():continue
  var focus:=Vector2(target.x,target.z)
  var pad:=35.
  var low:Vector2i=index(Vector3(focus.x-pad,0.,focus.y-pad))
  var high:Vector2i=index(Vector3(focus.x+pad,0.,focus.y+pad))
  for x in range(low.x,high.x+1):
   for z in range(low.y,high.y+1):
    var key:=Vector2i(x,z)
    if chunk_in_exterior(key):requested_view[key]=true
 if center!=last or edge!=stream_edge or requested_view!=stream_view_tiles:
  last=center
  stream_edge=edge
  stream_view_tiles=requested_view
  queue_chunks(center,edge,pos,initial)
 if not active.has(center) and chunk_in_exterior(center):
  # A load/teleport outside the warmed ring cannot leave the player above an empty world.
  active[center]=build(center)
  stream_pending.erase(center)
 if stream_pending.is_empty():return
 var stamp:=Time.get_ticks_usec()
 if stamp<stream_build_at:return
 for key in stream_pending:
  var path:=chunk_path(key)
  var packed:PackedScene
  if stream_requests.has(path):
   var status:=ResourceLoader.load_threaded_get_status(path)
   if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
   if status==ResourceLoader.THREAD_LOAD_LOADED:packed=ResourceLoader.load_threaded_get(path)
   stream_requests.erase(path)
  active[key]=build(key,packed)
  stream_pending.erase(key)
  stream_build_at=Time.get_ticks_usec()+STREAM_INTERVAL_US
  break

func queue_chunks(center:Vector2i,edge:Vector2i,pos:Vector3,initial:bool)->void:
 var required:Dictionary={}
 for x in range(-1,2):
  for z in range(-1,2):
   var key:=center+Vector2i(x,z)
   if chunk_in_exterior(key):required[key]=true
 stream_wanted=required.duplicate()
 stream_wanted.merge(stream_view_tiles)
 if not initial:
  for x in range(-1+mini(edge.x,0),2+maxi(edge.x,0)):
   for z in range(-1+mini(edge.y,0),2+maxi(edge.y,0)):
    var key:=center+Vector2i(x,z)
    if chunk_in_exterior(key):stream_wanted[key]=true
 for key in active.keys():
  if not stream_wanted.has(key):
   get_parent().release(active[key])
   active[key].queue_free()
   active.erase(key)
 stream_pending.clear()
 for key in stream_wanted:
  if not active.has(key):stream_pending.append(key)
 stream_pending.sort_custom(func(a:Vector2i,b:Vector2i)->bool:
  var priority_a:int=0 if required.has(a) else 1 if stream_view_tiles.has(a) else 2
  var priority_b:int=0 if required.has(b) else 1 if stream_view_tiles.has(b) else 2
  if priority_a!=priority_b:return priority_a<priority_b
  var here:=Vector2(pos.x,pos.z)
  return here.distance_squared_to((Vector2(a)+Vector2.ONE*.5)*chunk)<here.distance_squared_to((Vector2(b)+Vector2.ONE*.5)*chunk))
 if initial:
  # First load already occurs inside the loading transition; retain complete initial coverage.
  for key in stream_pending:active[key]=build(key)
  stream_edge=Vector2i(9,9)
  stream_pending.clear()
  return
 var paths:Dictionary={}
 for key in stream_pending:
  var path:=chunk_path(key)
  paths[path]=true
  if not stream_requests.has(path) and ResourceLoader.exists(path) and not ResourceLoader.has_cached(path):
   if ResourceLoader.load_threaded_request(path,"PackedScene",false)==OK:stream_requests[path]=true
 # Dispose finished requests that the player's route no longer needs, without ever blocking.
 for path in stream_requests.keys():
  if paths.has(path):continue
  var status:=ResourceLoader.load_threaded_get_status(path)
  if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
  if status==ResourceLoader.THREAD_LOAD_LOADED:ResourceLoader.load_threaded_get(path)
  stream_requests.erase(path)

func chunk_path(key:Vector2i)->String:
 return "res://Сцены/Участок/Чанк_%d_%d.tscn"%[key.x,key.y]

func ground_vertex_y(x:float,z:float)->float:
 if not use_height_cache:return height(x,z)
 var key:=Vector2i(int(x),int(z))
 if not height_cache.has(key):height_cache[key]=height(x,z)
 return height_cache[key]

func quad(st,x,z,step):
 for q in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
  var a=x+q.x*step
  var b=z+q.y*step
  st.set_uv(Vector2(a,b))
  st.add_vertex(Vector3(a,ground_vertex_y(a,b),b))
func surface(st,node,mat,floor_mesh):
 st.generate_normals()
 st.index()
 var mesh=MeshInstance3D.new()
 mesh.mesh=st.commit()
 mesh.material_override=mat
 node.add_child(mesh)
 if floor_mesh:
  mesh.create_trimesh_collision()
  if crypt and mine==null and mesh.get_child_count()>0:
   var floor_body:StaticBody3D=mesh.get_child(0)
   floor_body.set_meta(&"story_crypt_walk_floor",true)
func build(key:Vector2i,packed:PackedScene=null):
 var node=Node3D.new()
 add_child(node)
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var bounds:=exterior_bounds()
 use_height_cache=true
 height_cache.clear()
 for i in 20:
  for j in 20:
   var x:=key.x*100+i*5
   var z:=key.y*100+j*5
   if bounds.has_point(Vector2(x+2.5,z+2.5)):quad(st,x,z,5)
 use_height_cache=false
 height_cache.clear()
 surface(st,node,terrain_mat,true)
 var path:=chunk_path(key)
 if packed==null and ResourceLoader.exists(path):packed=load(path)
 if packed!=null:get_parent().populate(node,packed.instantiate())
 if rivers_enabled:rivers.add_chunk(key,node,self)
 if sea_enabled:sea.add_chunk(key,node,self)
 return node
var cells2={}
var gate_open=false
var fog_origin=Vector2(500,500)
var rays=PackedFloat32Array()
var walls=[]
func sight(point):
 if rays.size()!=360:return false
 var vec=Vector2(point.x,point.z)-fog_origin
 return vec.length()<rays[posmod(roundi(vec.angle()*180/PI),360)]+.45
func reveal(pos):
 var here=Vector2(pos.x,pos.z)
 if here.distance_to(fog_origin)<.23:return
 fog_origin=here
 rays.resize(360)
 for n in 360:
  var dir=Vector2.RIGHT.rotated(n*PI/180.)
  var dist=.1
  while dist<16:
   var q=here+dir*dist
   if not cells2.has(Vector2i((q*2).floor())) or (mine==null and not gate_open and abs(q.y+40)<.3 and abs(q.x)<2):break
   dist+=.25
  rays[n]=dist
 terrain_mat.set_shader_parameter("eye",here)
 terrain_mat.set_shader_parameter("limits",rays)
 for wall in walls:
  wall.visible=wall.position.distance_to(pos)<17 and (sight(wall.position) or sight(wall.position+Vector3(.4,0,.4)) or sight(wall.position-Vector3(.4,0,.4)))
func underground():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var visible_floor:=SurfaceTool.new()
 if mine!=null:visible_floor.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rooms:Array=mine.floorspace() if mine!=null else JSON.parse_string(FileAccess.get_file_as_string("res://Код/Залы.json"))
 for a in rooms:
  for x in range(int(a[0]*2),int((a[0]+a[2])*2)):
   for z in range(int(a[1]*2),int((a[1]+a[3])*2)):
    var k=Vector2i(x,z)
    if not cells2.has(k):
     quad(st,x*.5,z*.5,.5)
     if mine!=null and not mine.hides_floor_tile(Vector2(x*.5+.25,z*.5+.25)):quad(visible_floor,x*.5,z*.5,.5)
    cells2[k]=a[4]
    if x%2==0 and z%2==0:tiles[Vector2i(x/2,z/2)]=true
 surface(st,self,terrain_mat,true)
 if mine!=null:
  get_child(-1).hide()
  surface(visible_floor,self,terrain_mat,false)
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=preload("res://Ресурсы игры/rocky_terrain_02_diff_1k.jpg")
 mat.uv1_triplanar=true
 mat.uv1_world_triplanar=true
 mat.uv1_scale=Vector3.ONE*.45
 var entry_stone=mat.duplicate() as StandardMaterial3D
 entry_stone.albedo_texture=preload("res://Ресурсы игры/cobblestone_floor_01_diff_1k.jpg")
 entry_stone.albedo_color=Color("b8bcc4")
 entry_stone.uv1_scale=Vector3.ONE*.32
 var seen={}
 for k in cells2:
  for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
   var side=Vector2i(abs(dir.y),abs(dir.x))
   if cells2.has(k+dir) or seen.has(Vector4i(k.x,k.y,dir.x,dir.y)):continue
   var length=0
   while length<4:
    var j=k+side*length
    var mark=Vector4i(j.x,j.y,dir.x,dir.y)
    if not cells2.has(j) or cells2.has(j+dir) or seen.has(mark):break
    seen[mark]=true
    length+=1
   var p=Vector2(k)*.5+Vector2.ONE*.25+Vector2(dir)*.25+Vector2(side)*(length-1)*.25
   var wall:Node3D
   var h:float=1. if dir.y>0 else cells2[k]+.24
   if mine!=null:
    wall=mine.wall_segment(length*.5,h,dir.y<=0,posmod(k.x*3+k.y*7,9)==0)
    add_child(wall)
   else:
    wall=preload("res://Ресурсы игры/mini/wall.glb").instantiate()
    add_child(wall)
    var m=wall.find_children("*","MeshInstance3D",true,false)[0]
    m.material_override=entry_stone if p.y>=4.5 else mat
    var size=m.get_aabb().size
    wall.scale=Vector3((length*.5+.02)/size.x,h/size.y,.7/size.z)
   wall.position=Vector3(p.x,height(p.x,p.y)-.24,p.y)
   if dir.x:wall.rotation.y=PI/2
   walls.append(wall)
   var wall_body:StaticBody3D=get_parent().solid(wall,.7 if dir.x else length*.5,length*.5 if dir.x else .7,self)
   if mine==null and dir.y>0:wall_body.set_meta(&"story_crypt_camera_edge",true)
 if mine!=null:mine.populate_floor(self)
 else:get_parent().populate(self,preload("res://Сцены/Участок/Склеп.tscn").instantiate())
