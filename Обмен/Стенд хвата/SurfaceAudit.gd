extends SceneTree
# Run with -s res://SurfaceAudit.gd. Files stay inside the local import cache.
var stream:FileAccess
func _initialize():
 run.call_deferred()

func array(data):
 stream.store_32(data.size())
 stream.store_buffer(data.to_byte_array())

func matrix(t:Transform3D):
 for axis in [t.basis.x,t.basis.y,t.basis.z,t.origin]:
  for n in 3:stream.store_float(axis[n])

func run():
 var lab=load("res://Main.tscn").instantiate()
 lab.cpu_cut=true
 lab.ranged="--ranged" in OS.get_cmdline_user_args()
 lab.walking="--walk" in OS.get_cmdline_user_args()
 var prefix=("walkshot" if lab.walking else "shot") if lab.ranged else "body"
 root.add_child(lab)
 lab.paused=true
 for b in 2:
  lab.model_index=b
  lab.mode_index=10
  lab.rebuild()
  stream=FileAccess.open("res://.godot/%s%d.bin"%[prefix,b],FileAccess.WRITE)
  stream.store_32(lab.worn.size())
  for piece in lab.worn:
   var points=PackedVector3Array()
   for m in piece[0].find_children("*","MeshInstance3D",true,false):
    points.append_array((piece[0].global_transform.affine_inverse()*m.global_transform)*m.mesh.get_faces())
   stream.store_line(piece[4])
   array(points)
  var exported={}
  for pose in (1 if lab.ranged else 3):
   lab.pose_index=pose
   for mode in ([10] if lab.ranged else [0,2,3,4,5,6,7,8,9,14,1,10,11,12,13]):
    lab.mode_index=mode
    lab.rebuild()
    # Even ticks are displayed poses, odd ticks sample the midpoint.
    for f in roundi(lab.duration*60)+1:
     lab.apply_clip(minf(f/60.,lab.duration))
     stream.store_line("%d %d %d"%[pose,mode,f])
     # Read the actual CPU-fitted mesh that is passed to the renderer.
     var shown=lab.cloth.mesh
     var id=shown.get_instance_id()
     stream.store_64(id)
     if not exported.has(id):
      var arrays=shown.surface_get_arrays(0)
      array(lab.cloth.global_transform*arrays[Mesh.ARRAY_VERTEX])
      array(arrays[Mesh.ARRAY_INDEX])
      exported[id]=true
     for piece in lab.worn:matrix(piece[0].global_transform)
    await process_frame
  stream.close()
 var fit=load("res://LayerFit.gd")
 print("SURFACE_EXPORT_OK replay=",fit.hits," live=",fit.misses)
 quit()
