extends RefCounted

# Original lightweight strokes for the current humanoid rigs; no extra imported model.
const BONES=["upperarm_l","upperarm_r","lowerarm_l","lowerarm_r","thigh_l","thigh_r","calf_l","calf_r","neck_01"]

static func install(player:AnimationPlayer,skeleton:Skeleton3D)->void:
 var root:=player.get_node_or_null(player.root_node)
 if root==null:return
 var idle:Animation
 for clip in player.get_animation_list():
  if String(clip).to_lower().begins_with("idle"):
   idle=player.get_animation(clip)
   break
 if idle==null:return
 var library:=AnimationLibrary.new()
 var prefix:=String(root.get_path_to(skeleton))
 for moving:bool in [true,false]:
  var animation:Animation=idle.duplicate()
  animation.length=1.28 if moving else 1.65
  animation.loop_mode=Animation.LOOP_LINEAR
  for i in BONES.size():
   var bone:=skeleton.find_bone(BONES[i])
   if bone<0:continue
   var path:=NodePath(prefix+":"+BONES[i])
   var old_track:=idle.find_track(path,Animation.TYPE_ROTATION_3D)
   var resting:=skeleton.get_bone_pose_rotation(bone)
   if old_track>=0:resting=idle.rotation_track_interpolate(old_track,0.)
   var replace_track:=animation.find_track(path,Animation.TYPE_ROTATION_3D)
   if replace_track>=0:animation.remove_track(replace_track)
   var track:=animation.add_track(Animation.TYPE_ROTATION_3D)
   animation.track_set_path(track,path)
   var axes:=skeleton.get_bone_global_rest(bone).basis.orthonormalized().get_rotation_quaternion()
   for phase in 9:
    var angle:=float(phase)/8.*TAU
    var hand_offset:=angle+PI*float(i%2)
    var side:=1. if i%2==0 else -1.
    var x:=0.
    var z:=0.
    if i<2:
     x=(.62+.48*sin(hand_offset)) if moving else (.30+.17*sin(angle))
     z=side*(.56+.21*cos(angle))
    elif i<4:x=-.30-.36*cos(hand_offset)
    elif i<6:x=.24*sin(hand_offset)
    elif i<8:x=-.21-.15*cos(hand_offset)
    elif moving:x=-.22
    var swing:=Quaternion(Vector3.RIGHT,x)*Quaternion(Vector3.BACK,z)
    animation.rotation_track_insert_key(track,float(phase)/8.*animation.length,(resting*(axes.inverse()*swing*axes)).normalized())
  library.add_animation(&"stroke" if moving else &"tread",animation)
 player.add_animation_library(&"river",library)

static func play_water(player:AnimationPlayer,moving:bool)->void:
 var clip:=&"river/stroke" if moving else &"river/tread"
 if player.has_animation(clip) and player.current_animation!=clip:player.play(clip,.15)
