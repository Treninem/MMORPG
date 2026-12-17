extends RefCounted
const RELEASE=.6
const HOLD=Vector3(0,-.083,0)
const SIZE=.55
var bow:Node3D
var bolt:Node3D
var launch:Transform3D
var flight:Transform3D

func mount(lab):
 bow=preload("res://assets/crossbow_1handed.gltf").instantiate()
 bolt=preload("res://assets/arrow.gltf").instantiate()
 lab.right.add_child(bow)
 lab.gear.add_child(bolt)
 for item in [bow,bolt]:
  for mesh in item.find_children("*","MeshInstance3D",true,false):
   for j in mesh.mesh.get_surface_count():
    mesh.set_surface_override_material(j,lab.finish(mesh.mesh.surface_get_material(j)))
 var basis=Basis(Vector3.LEFT,Vector3.BACK,Vector3.UP)*Basis(Vector3.RIGHT,.196)
 bow.transform=Transform3D(basis*SIZE,Vector3.UP*lab.PALM-basis*(HOLD*SIZE))
 lab.contacts.append([bow,HOLD,lab.right,Vector3.UP*lab.PALM])

const SEAT=Vector3(0,.177,.65)
const TAIL=Vector3(0,0,.30)

func guide(lab,t:float):
 var weight=smoothstep(1.76,2.1,t)*(1.-smoothstep(2.17,2.55,t))
 if weight<=0.:return
 # Bring the stock within reach before the left hand places the bolt.
 var shoulder=lab.bone_p("upperarm_l")
 var elbow=lab.bone_p("lowerarm_l")
 var reach=shoulder.distance_to(elbow)+elbow.distance_to(lab.bone_p("hand_l"))+lab.PALM-.016
 var delta=bow.to_global(SEAT-TAIL)-shoulder
 var shift=(delta.limit_length(reach)-delta)*weight
 var grip=lab.bone_p("hand_r")+shift
 var orientation=lab.right.global_basis
 var mid=lab.bone_p("lowerarm_r")
 var top=lab.bone_p("upperarm_r")
 var length1=top.distance_to(mid)
 var length2=mid.distance_to(lab.bone_p("hand_r"))
 var axis=top.direction_to(grip)
 var dist=clampf(top.distance_to(grip),.01,length1+length2-.001)
 var along=(length1*length1+dist*dist-length2*length2)/(2.*dist)
 var side=(mid-top).slide(axis).normalized()
 lab.rotate_to("upperarm_r",axis*along+side*sqrt(maxf(0.,length1*length1-along*along)))
 lab.rotate_to("lowerarm_r",grip-lab.bone_p("lowerarm_r"))
 var parent=lab.rig.get_bone_parent(lab.right.bone_idx)
 var local=(lab.rig.global_basis*lab.rig.get_bone_global_pose(parent).basis).inverse()*orientation
 lab.rig.set_bone_pose_rotation(lab.right.bone_idx,local.orthonormalized().get_rotation_quaternion())
 lab.rig.force_update_all_bone_transforms()
 lab.right.transform=lab.rig.get_bone_global_pose(lab.right.bone_idx)
 var ids=[]
 var rest=[]
 for name in ["upperarm_l","lowerarm_l","hand_l"]:
  var id=lab.rig.find_bone(name)
  ids.append(id)
  rest.append(lab.rig.get_bone_pose_rotation(id))
 var goal=bow.to_global(SEAT-TAIL)
 var direction=lab.bone_p("upperarm_l").direction_to(goal)
 lab.arm("l",goal,direction)
 for i in ids.size():
  var q=lab.rig.get_bone_pose_rotation(ids[i])
  lab.rig.set_bone_pose_rotation(ids[i],rest[i].slerp(q,weight))
 lab.rig.force_update_all_bone_transforms()

func sample(t:float,left:BoneAttachment3D):
 var rail=bow.global_transform*Transform3D(Basis(Vector3.RIGHT,-PI/2)*1.12,SEAT)
 if is_equal_approx(t,RELEASE) or (t==0. and launch==Transform3D.IDENTITY):launch=rail
 bolt.visible=true
 if t<RELEASE or t>=1.15:flight=Transform3D.IDENTITY
 if t<RELEASE:
  bolt.global_transform=rail
 elif t<1.15:
  var origin=launch if flight==Transform3D.IDENTITY else flight
  var dt=t-RELEASE
  var velocity=-origin.basis.y.normalized()*12.
  var fall=Vector3.DOWN*9.81
  var rot=Basis(Quaternion(velocity.normalized(),(velocity+fall*dt).normalized()))
  bolt.global_transform=Transform3D(rot*origin.basis,origin.origin+velocity*dt+fall*dt*dt*.5)
 elif t<1.65:
  bolt.visible=false
 else:
  var palm=left.to_global(Vector3.UP*.067)
  rail.origin=(palm+bow.global_basis*TAIL).lerp(rail.origin,smoothstep(2.1,2.17,t))
  bolt.global_transform=rail
