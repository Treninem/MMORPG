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
 root.add_child(lab)
 lab.paused=true
 for b in 2:
  lab.model_index=b
  lab.mode_index=10
  lab.rebuild()
  stream=FileAccess.open("res://.godot/body%d.bin"%b,FileAccess.WRITE)
  var a=lab.cloth.mesh.surface_get_arrays(0)
  array(a[Mesh.ARRAY_VERTEX])
  array(a[Mesh.ARRAY_INDEX])
  array(a[Mesh.ARRAY_BONES])
  array(a[Mesh.ARRAY_WEIGHTS])
  stream.store_32(lab.worn.size())
  for piece in lab.worn:
   var points=PackedVector3Array()
   for m in piece[0].find_children("*","MeshInstance3D",true,false):
    points.append_array((piece[0].global_transform.affine_inverse()*m.global_transform)*m.mesh.get_faces())
   stream.store_line(piece[4])
   array(points)
  stream.store_32(lab.rig.get_bone_count())
  for pose in 3:
   lab.pose_index=pose
   for mode in lab.FILES.size():
    lab.mode_index=mode
    lab.rebuild()
    for f in 13:
     lab.apply_clip(lab.duration*f/12.)
     stream.store_line("%d %d %d"%[pose,mode,f])
     for i in lab.rig.get_bone_count():
      matrix(lab.rig.get_bone_global_pose(i)*lab.rig.get_bone_global_rest(i).affine_inverse())
     for piece in lab.worn:matrix(piece[0].global_transform)
    await process_frame
  stream.close()
 print("SURFACE_EXPORT_OK")
 quit()
