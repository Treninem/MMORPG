extends SceneTree
func _initialize():run.call_deferred()

func run():
 var lab=load("res://Main.tscn").instantiate()
 root.add_child(lab)
 lab.paused=true
 lab.ranged=true
 var failed=false
 var args=OS.get_cmdline_user_args()
 var surface=int(args[0]) if args else 0
 lab.set_ground(surface)
 print("GROUND ",surface)
 for body in 2:
  lab.model_index=body
  lab.walking=false
  lab.rebuild()
  var boots=[]
  for piece in lab.worn:
   if not piece[4].begins_with("foot_"):continue
   var part=piece[0]
   var vertices=PackedVector3Array()
   for mesh in part.find_children("*","MeshInstance3D",true,false):
    vertices.append_array((part.global_transform.affine_inverse()*mesh.global_transform)*mesh.mesh.get_faces())
   boots.append([part,vertices,part.global_transform*vertices,piece[4]])
  if boots.size()!=2:quit(1);return
  for mode in ["stand","walk","switch"]:
   lab.walking=mode=="walk"
   lab.gait=float(lab.walking)
   lab.clock_time=0.
   lab.apply_clip(0.)
   var error=0.
   var floor_error=0.
   var peak=0.
   for i in 349:
    if mode=="switch" and i in [51,88,193,248,275,287]:lab.walking=not lab.walking
    if i:lab.advance(1./120.)
    var contacts=0
    for boot in boots:
     var points=boot[0].global_transform*boot[1]
     var bottom=INF
     var phase=fposmod(i/174.+(.5 if boot[3]=="foot_r" else 0.),1.)
     var support=lab.gait==0. or phase<=.5 or phase>=.95
     for k in points.size():
      var point=points[k]
      var clearance=lab.floor_mesh.basis.y.dot(point)
      if surface>=3:
       var stair=clampi(floori(point.z/.4)+3,0,5)
       var step=lab.stairs.get_child(stair)
       clearance=point.y-step.position.y-step.mesh.size.y*.5
       if support and stair!=(3 if boot[3]=="foot_l" else 2):failed=true
      bottom=minf(bottom,clearance)
      if support:error=maxf(error,points[k].distance_to(boot[2][k]))
     peak=maxf(peak,bottom)
     floor_error=maxf(floor_error,absf(bottom) if support else -bottom)
     if support:contacts+=1
    if contacts<1:failed=true
   print("FOOT ",body," ",mode," drift_mm=",error*1000," floor_mm=",floor_error*1000," lift=",peak)
   if error>.001 or floor_error>.001 or (mode=="walk" and peak<.1):failed=true
 print("FOOT_OK=",not failed)
 quit(int(failed))
