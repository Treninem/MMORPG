extends RefCounted

# A coarse, static land corridor; every leg still uses the normal local planner and physics.
const SCALE:=24.
const ORIGIN:=Vector2(1.,-124.) # A grid row follows the existing bridge deck.
var grid:=AStarGrid2D.new()
var ready:=false
var building:=false
var from_x:=0
var to_x:=0
var from_z:=0
var to_z:=0
var cursor:=Vector2i.ZERO

func cell(p:Vector2)->Vector2i:
 return Vector2i(((p-ORIGIN)/SCALE).round())

func world_point(p:Vector2i)->Vector2:
 return ORIGIN+Vector2(p)*SCALE

func begin(terrain)->void:
 if ready or building:return
 var bounds:Rect2=terrain.exterior_bounds(1.)
 var low:=Vector2i(((bounds.position-ORIGIN)/SCALE).ceil())
 var high:=Vector2i(((bounds.end-ORIGIN)/SCALE).floor())
 grid.region=Rect2i(low,high-low+Vector2i.ONE)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 grid.update()
 # Only authored river and sea regions contain water. No terrain traversal outside the route.
 if not terrain.rivers_enabled and not terrain.sea_enabled:
  ready=true
  return
 var wet_low:=cell(Vector2(-410.,-325.))
 var wet_high:=cell(Vector2(1850.,1615.))
 from_x=maxi(low.x,wet_low.x)
 to_x=mini(high.x,wet_high.x)
 from_z=maxi(low.y,wet_low.y)
 to_z=mini(high.y,wet_high.y)
 cursor=Vector2i(from_x,from_z)
 building=true

func tick(terrain)->void:
 if not building:return
 var budget:=Time.get_ticks_usec()+1200
 var jobs:=0
 while cursor.x<=to_x:
  var p:=world_point(cursor)
  if not is_inf(float(terrain.water_surface(p))):grid.set_point_solid(cursor,true)
  cursor.y+=1
  if cursor.y>to_z:
   cursor.y=from_z
   cursor.x+=1
  jobs+=1
  if jobs>=640 or (jobs%32==0 and Time.get_ticks_usec()>=budget):return
 building=false
 ready=true

func near_solid_endpoint(p:Vector2)->Vector2i:
 var main:=cell(p)
 if grid.is_in_boundsv(main) and not grid.is_point_solid(main):return main
 var found:=Vector2i(-99999,-99999)
 var dist:=INF
 for x in range(-2,3):
  for z in range(-2,3):
   var key:=main+Vector2i(x,z)
   if not grid.is_in_boundsv(key) or grid.is_point_solid(key):continue
   var d:=p.distance_squared_to(world_point(key))
   if d<dist:
    dist=d
    found=key
 return found

func plan(start:Vector2,goal:Vector2)->Array[Vector2]:
 var result:Array[Vector2]=[]
 var a:=near_solid_endpoint(start)
 var b:=near_solid_endpoint(goal)
 if not grid.is_in_boundsv(a) or not grid.is_in_boundsv(b):return result
 var keys:=grid.get_id_path(a,b)
 if keys.is_empty():return result
 for i in range(1,keys.size()):
  var p:=world_point(keys[i])
  if p.distance_to(goal)>.75:result.append(p)
 result.append(goal)
 return result
