extends SceneTree

# The terrain draws each authored road with width + .36 m (a fringe on both sides).
const ROAD_FRINGE=.18
const WALK_MARGIN=.42 # Matches Мир.solid() pathfinding exclusion around explicit footprints.
var strips:Array=[]
var failures:int=0
var inspected:int=0

func _initialize():run.call_deferred()

func box_2d(box:AABB)->Rect2:
 return Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z))

func bounds_of_branch(n:Node3D,tr:Transform3D)->AABB:
 var current:=AABB()
 if n is MeshInstance3D and n.mesh:
  current=tr*n.get_aabb()
 if n is CollisionShape3D and not n.disabled and n.shape:
  current=tr*n.shape.get_debug_mesh().get_aabb()
 for c in n.get_children():
  if not c is Node3D:continue
  var b:=bounds_of_branch(c,tr*c.transform)
  if b.has_volume():current=current.merge(b) if current.has_volume() else b
 return current

func authored_strip(row:Array)->Array:
 var curve=Curve2D.new()
 var points=PackedVector2Array()
 for point in row[1]:points.append(Vector2(point[0],point[1]))
 for i in points.size():
  var arm:Vector2=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)])*.12
  curve.add_point(points[i],-arm,arm)
 curve.bake_interval=.22
 return [float(row[0])*.5+ROAD_FRINGE,curve.get_baked_points()]

func segment_box_distance(a:Vector2,b:Vector2,rect:Rect2)->float:
 var corners=[rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
 if rect.has_point(a) or rect.has_point(b):return 0.
 var dist:=minf(a.distance_to(a.clamp(rect.position,rect.end)),b.distance_to(b.clamp(rect.position,rect.end)))
 for i in corners.size():
  if Geometry2D.segment_intersects_segment(a,b,corners[i],corners[(i+1)%4])!=null:return 0.
  var closest:Vector2=Geometry2D.get_closest_point_to_segment(corners[i],a,b)
  dist=minf(dist,closest.distance_to(corners[i]))
 return dist

func corridor(rect:Rect2)->Array:
 var clearance:=INF
 var anchor:=Vector2.ZERO
 for strip in strips:
  var ring:float=strip[0]
  var pts:PackedVector2Array=strip[1]
  for i in range(1,pts.size()):
   var a:=pts[i-1]
   var b:=pts[i]
   var segment_box:=Rect2(a.min(b),a.max(b)-a.min(b)).grow(ring+8.)
   if not segment_box.intersects(rect):continue
   var gap:=segment_box_distance(a,b,rect)-ring
   if gap<clearance:
    clearance=gap
    anchor=Geometry2D.get_closest_point_to_segment(rect.get_center(),a,b)
 return [clearance,anchor]

func include_low_mesh(n:Node3D,tr:Transform3D,foot:Rect2,ceiling:float)->Rect2:
 if n is MeshInstance3D and n.mesh:
  for i in n.mesh.get_surface_count():
   var vertices:PackedVector3Array=n.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
   for vertex in vertices:
    var v:Vector3=tr*vertex
    if v.y<=ceiling:foot=foot.expand(Vector2(v.x,v.z))
 for child in n.get_children():
  if child is Node3D:foot=include_low_mesh(child,tr*child.transform,foot,ceiling)
 return foot

func suggest(foot:Rect2,anchor:Vector2)->Vector2:
 var origin:=foot.get_center()
 var away:=(origin-anchor).normalized()
 if away==Vector2.ZERO:away=Vector2.RIGHT
 var offset:=Vector2.ZERO
 for radius_step in range(1,21):
  for spoke in [0,1,-1,2,-2,3,-3,4,-4,5,-5,6,-6,7,-7,8,-8,9,-9,10,-10,11,-11,12]:
   var candidate:=away.rotated(float(spoke)*TAU/24.)*float(radius_step)*.25
   candidate=candidate.snapped(Vector2(.05,.05))
   if corridor(Rect2(foot.position+candidate,foot.size))[0]>.40:return candidate
 return offset

func inspect(n:Node3D,parent_transform:Transform3D,scene:String):
 var tr:=parent_transform*n.transform
 var asset:=n.scene_file_path.get_file().to_lower()
 var roadside_decor:bool=n.get_meta("roadside_decor",false) or "commontree" in asset or "tree_default" in asset or "tree_detailed" in asset or "bush" in asset
 if roadside_decor:
  var foot:Rect2
  if n.has_meta("foot"):
   # Gameplay creates this exact world-axis rectangle. Do not include an overhead canopy.
   var size:Vector2=n.get_meta("foot")
   foot=Rect2(Vector2(tr.origin.x,tr.origin.z)-size*.5,size).grow(WALK_MARGIN)
   foot=include_low_mesh(n,tr,foot,tr.origin.y+.85)
  else:
   var mesh:=bounds_of_branch(n,tr)
   if not mesh.has_volume():
    print("ROAD FAIL missing footprint ",scene," ",n.name)
    failures+=1
    return
   foot=box_2d(mesh)
  inspected+=1
  var collision:=corridor(foot)
  if collision[0]<0.:
   failures+=1
   print("ROAD HIT ",scene,"|",n.name,"|",Vector2(tr.origin.x,tr.origin.z),"|",collision[0],"|",collision[1],"|",foot.size)
   if "--suggest" in OS.get_cmdline_user_args():print("ROAD MOVE ",scene,"|",n.name,"|",suggest(foot,collision[1]))
  return
 for child in n.get_children():
  if child is Node3D:inspect(child,tr,scene)

func run():
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://Код/Дороги.json"))
 if not data is Array:quit(2);return
 for row in data:strips.append(authored_strip(row))
 # Edge case: centre outside a 4 m road but part of the footprint inside.
 if not is_equal_approx(segment_box_distance(Vector2(0,-5),Vector2(0,5),Rect2(1.7,-.5,1.8,1)),1.7):
  print("ROAD FAIL segment/box fixture")
  failures+=1
 var files=DirAccess.get_files_at("res://Сцены/Участок/")
 var paths:PackedStringArray=[]
 for f in files:
  if f.begins_with("Чанк_") and f.ends_with(".tscn"):paths.append("res://Сцены/Участок/"+f)
 # Optional args: audit other staged world fragments as actual scene instances.
 for p in OS.get_cmdline_user_args():
  if p.begins_with("res://") and p.ends_with(".tscn"):paths.append(p)
 for path in paths:
  var src=load(path)
  if not src is PackedScene:
   failures+=1
   continue
  var scene=src.instantiate()
  if scene is Node3D:inspect(scene,Transform3D.IDENTITY,path.get_file())
  scene.free()
 if inspected<1:failures+=1
 print("ROAD_FAIL ",failures," decor=",inspected," roads=",strips.size()," scenes=",paths.size())
 quit(0 if failures==0 else 1)
