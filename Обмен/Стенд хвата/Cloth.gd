extends RefCounted

const SOURCE=preload("res://assets/cloth/male_casualsuit01.obj")
const FABRIC=preload("res://assets/cloth/male_casualsuit01_diffuse.png")

static func rest(rig:Skeleton3D,key:String)->Vector3:
 return rig.get_bone_global_rest(rig.find_bone(key)).origin

static func build(rig:Skeleton3D,covered:bool)->ArrayMesh:
 var a=SOURCE.surface_get_arrays(0)
 var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var weights=PackedFloat32Array()
 var bones=PackedInt32Array()
 var zones=PackedInt32Array()
 var waist=rest(rig,"pelvis")
 var neck=rest(rig,"neck_01")
 var shoulder=rest(rig,"upperarm_l")
 var hip=rest(rig,"thigh_l")
 var knee=rest(rig,"calf_l")
 var ankle=rest(rig,"foot_l")
 var cuff=rest(rig,"hand_l").x
 var elbow=rest(rig,"lowerarm_l").x
 for i in verts.size():
  var p=verts[i]
  var x=absf(p.x)
  var side="_l" if p.x>=0 else "_r"
  var u="pelvis"
  var v="spine_01"
  var t=0.
  var pos=Vector3.ZERO
  var zone=0
  if p.y<.85:
   var f=clampf((.15-p.y)/7.6,0.,1.)
   var h=lerpf(hip.y,ankle.y,f)+maxf(0,p.y-.15)*.096
   var shift=lerpf(.88,1.93,smoothstep(.0,.88,f))
   var lateral=hip.x+(x-shift)*.092
   pos=Vector3(lerpf(x*.107,lateral,smoothstep(.0,.25,f)),h,lerpf(hip.z,ankle.z,f)+(p.z-.2)*.10)
   if h>knee.y+.12:
    v="thigh"+side
    t=smoothstep(.01,.17,f)
   else:
    u="thigh"+side
    v="calf"+side
    t=smoothstep(-.095,.095,knee.y-h)
   if covered:
    pos.x=lerpf(hip.x,pos.x,.68)
    pos.z=lerpf(lerpf(hip.z,ankle.z,f),pos.z,.64)
    if f<.30 or f>.68:zone=1
  else:
   var along=clampf(((x-1.68)*.59+(5.98-p.y)*.81)/5.,0.,1.)
   var sleeve=smoothstep(1.59,2.1,x)*smoothstep(1.4,2.,p.y)
   var h=lerpf(waist.y,neck.y,(p.y-.04)/6.7)
   var width=lerpf(.108,shoulder.x/1.82,smoothstep(3.,6.,p.y))
   pos=Vector3(x*width,h,waist.z+(p.z-.18)*.118)
   var sx=lerpf(shoulder.x,cuff,along)
   var cross_section=(x-1.68)*.81+(p.y-5.98)*.59
   var sleeve_pos=Vector3(sx,shoulder.y+cross_section*.089,shoulder.z+(p.z-.10-1.52*smoothstep(.48,1.,along))*.091)
   pos=pos.lerp(sleeve_pos,sleeve)
   if sleeve>.01:
    u="spine_03"
    v="upperarm"+side
    t=sleeve
    if sx>elbow-.075 and sleeve>.9:
     u="upperarm"+side
     v="lowerarm"+side
     t=smoothstep(elbow-.075,elbow+.075,sx)
   elif p.y<2.8:
    t=smoothstep(.85,2.8,p.y)
   else:
    u="spine_01"
    v="spine_03"
    t=smoothstep(2.8,5.1,p.y)
   if covered and sleeve<.04 and p.y<5.55:zone=1
  pos.x*=signf(p.x)
  verts[i]=pos
  zones.append(zone)
  bones.append_array(PackedInt32Array([rig.find_bone(u),rig.find_bone(v),0,0]))
  weights.append_array(PackedFloat32Array([1.-t,t,0,0]))
 var ids=PackedInt32Array()
 var normals=PackedVector3Array()
 normals.resize(verts.size())
 for i in range(0,indices.size(),3):
  var x=indices[i]
  var y=indices[i+1]
  var z=indices[i+2]
  if zones[x]*zones[y]*zones[z]==1:continue
  var n=(verts[z]-verts[x]).cross(verts[y]-verts[x]).normalized()
  for k in [x,y,z]:
   normals[k]+=n
   ids.append(k)
 for i in normals.size():normals[i]=normals[i].normalized()
 a[Mesh.ARRAY_INDEX]=ids
 a[Mesh.ARRAY_VERTEX]=verts
 a[Mesh.ARRAY_NORMAL]=normals
 a[Mesh.ARRAY_TANGENT]=null
 a[Mesh.ARRAY_BONES]=bones
 a[Mesh.ARRAY_WEIGHTS]=weights
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=FABRIC
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mesh.surface_set_material(0,mat)
 return mesh
