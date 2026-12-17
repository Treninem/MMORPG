extends RefCounted
# Build a support polytope around each rigid part in its own coordinates.
# Clip the posed textile against the outside planes, preserving UVs.
var shells=[]
var source:Array
var ids:PackedInt32Array
var inverse:Array[Transform3D]=[]
var surface=ArrayMesh.new()
var original:Material
var points:PackedVector3Array
var normals:PackedVector3Array
var uv:PackedVector2Array

const PACK="res://fixtures/cloth.bin"
static var baking=false
static var recipes={}
static var loaded=false
static var pack:FileAccess
static func save_pack():
 var file=FileAccess.open(PACK,FileAccess.WRITE)
 var index={}
 for token in recipes:
  index[token]=file.get_position()
  file.store_var(recipes[token])
 var offset=file.get_position()
 file.store_var(index)
 file.store_64(offset)
 file.close()

static var hits=0
static var misses=0
var signature:String

func digest(value)->String:
 var h=HashingContext.new()
 h.start(HashingContext.HASH_SHA256)
 h.update(var_to_bytes(value))
 return h.finish().hex_encode()

func _init(rig:Skeleton3D,mesh:ArrayMesh,worn:Array,prepared:Array=[]):
 original=mesh.surface_get_material(0)
 if prepared.size()==worn.size() and not prepared.is_empty():
  for i in worn.size():
   shells.append([worn[i][0],prepared[i][0],prepared[i][1]])
  return
 source=mesh.surface_get_arrays(0)
 ids=source[Mesh.ARRAY_INDEX]
 for i in rig.get_bone_count():
  inverse.append(rig.get_bone_global_rest(i).affine_inverse())
 for piece in worn:
  var part=piece[0]
  var vertices=PackedVector3Array()
  for m in part.find_children("*","MeshInstance3D",true,false):
   for j in m.mesh.get_surface_count():
    vertices.append_array((part.global_transform.affine_inverse()*m.global_transform)*m.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX])
  var bounds=AABB(vertices[0],Vector3.ZERO)
  for v in vertices:bounds=bounds.expand(v)
  var planes:Array[Plane]=[]
  var scale:Vector3=piece[5]
  for x in range(-1,2):
   for y in range(-1,2):
    for z in range(-1,2):
     if x==0 and y==0 and z==0:continue
     var n=(Vector3(x,y,z)*scale).normalized()
     var dist=-INF
     for v in vertices:dist=maxf(dist,n.dot(v))
     planes.append(Plane(n,dist))
  shells.append([part,planes,bounds])

 signature=digest([source,shells.map(func(item):return item.slice(1))])

func load_recipes():
 if not baking and not loaded:
  loaded=true
  if FileAccess.file_exists(PACK):
   pack=FileAccess.open(PACK,FileAccess.READ)
   pack.seek_end(-8)
   pack.seek(pack.get_64())
   recipes=pack.get_var()

func pose(rig:Skeleton3D,cache:Dictionary)->ArrayMesh:
 load_recipes()
 var matrices:Array[Transform3D]=[]
 for i in inverse.size():matrices.append(rig.get_bone_global_pose(i)*inverse[i])
 var key=[signature,rig.get_bone_global_rest(8)]
 for m in matrices:key.append(m)
 for shell in shells:key.append(shell[0].global_transform)
 if cache.has(key):return cache[key]
 var src:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
 var ns:PackedVector3Array=source[Mesh.ARRAY_NORMAL]
 var joints:PackedInt32Array=source[Mesh.ARRAY_BONES]
 var w:PackedFloat32Array=source[Mesh.ARRAY_WEIGHTS]
 points=src.duplicate()
 normals=ns.duplicate()
 uv=source[Mesh.ARRAY_TEX_UV].duplicate()
 for i in src.size():
  var k=i*4
  var a=matrices[joints[k]]
  var b=matrices[joints[k+1]]
  points[i]=(a*src[i]).lerp(b*src[i],w[k+1])
  normals[i]=(a.basis*ns[i]).lerp(b.basis*ns[i],w[k+1]).normalized()
 var active=ids
 # Only replay exact matches. New geometry and intermediate poses use live clipping.
 var token=digest(key)
 if recipes.has(token):
  hits+=1
  var record=recipes[token]
  if not baking:
   pack.seek(record)
   record=pack.get_var()
  var recipe=bytes_to_var(record[1].decompress(record[0],FileAccess.COMPRESSION_ZSTD))
  var parents:PackedInt32Array=recipe[0]
  var ratios:PackedFloat32Array=recipe[1]
  active=recipe[2]
  for k in ratios.size():
   var a=parents[k*2]
   var b=parents[k*2+1]
   var t=ratios[k]
   points.append(points[a].lerp(points[b],t))
   normals.append(normals[a].lerp(normals[b],t).normalized())
   uv.append(uv[a].lerp(uv[b],t))
 else:
  misses+=1
  var parents=PackedInt32Array()
  var ratios=PackedFloat32Array()
  for shell in shells:
   var tf:Transform3D=shell[0].global_transform
   var box:AABB=(tf*shell[2]).grow(.001)
   var masks=PackedInt64Array()
   masks.resize(points.size())
   var planes:Array[Plane]=[]
   for plane in shell[1]:
    var world:Plane=tf*plane
    world.d+=.0006
    planes.append(world)
   var upper=box.end
   var lower=box.position
   for i in points.size():
    var p=points[i]
    # Six extra axis-aligned bits eliminate distant triangles cheaply.
    if p.x<lower.x:masks[i]=1;continue
    if p.x>upper.x:masks[i]=2;continue
    if p.y<lower.y:masks[i]=4;continue
    if p.y>upper.y:masks[i]=8;continue
    if p.z<lower.z:masks[i]=16;continue
    if p.z>upper.z:masks[i]=32;continue
    masks[i]=-1
   var next=PackedInt32Array()
   var begin=0
   for j in range(0,active.size(),3):
    var a=active[j]
    var b=active[j+1]
    var c=active[j+2]
    var ma=masks[a]
    var mb=masks[b]
    var mc=masks[c]
    if ma>0 and mb>0 and mc>0 and (ma&mb&mc)!=0:continue
    if ma>0 and mb>0 and mc>0 and not box.intersects(AABB(points[a],Vector3.ZERO).expand(points[b]).expand(points[c])):continue
    if ma<0:ma=bits(points[a],planes);masks[a]=ma
    if mb<0:mb=bits(points[b],planes);masks[b]=mb
    if mc<0:mc=bits(points[c],planes);masks[c]=mc
    if ma>=0 and mb>=0 and mc>=0 and (ma&mb&mc)!=0:continue
    if j>begin:next.append_array(active.slice(begin,j))
    begin=j+3
    if (ma|mb|mc)==0:continue
    var poly=PackedInt32Array([a,b,c])
    for plane in planes:
     var outside=0
     for i in poly:
      if plane.is_point_over(points[i]):outside+=1
     if outside==0:continue
     if outside==poly.size():
      emit(poly,next)
      break
     var keep=PackedInt32Array()
     var inside=PackedInt32Array()
     var prev=poly[-1]
     var da=plane.distance_to(points[prev])
     for i in poly:
      var db=plane.distance_to(points[i])
      if (da>0)!=(db>0):
       var f=da/(da-db)
       if baking:
        parents.append(prev)
        parents.append(i)
        ratios.append(f)
       var idx=points.size()
       points.append(points[prev].lerp(points[i],f))
       normals.append(normals[prev].lerp(normals[i],f).normalized())
       uv.append(uv[prev].lerp(uv[i],f))
       keep.append(idx)
       inside.append(idx)
      if db>0:keep.append(i)
      else:inside.append(i)
      prev=i
      da=db
     emit(keep,next)
     poly=inside
   if begin>0:
    if begin<active.size():next.append_array(active.slice(begin))
    active=next
  if baking:
   var raw=var_to_bytes([parents,ratios,active])
   recipes[token]=[raw.size(),raw.compress(FileAccess.COMPRESSION_ZSTD)]
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=points
 data[Mesh.ARRAY_NORMAL]=normals
 data[Mesh.ARRAY_TEX_UV]=uv
 data[Mesh.ARRAY_INDEX]=active
 surface=ArrayMesh.new()
 surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 surface.surface_set_material(0,original)
 if cache.size()>=108:cache.erase(cache.keys()[0])
 cache[key]=surface
 return surface

func emit(poly:PackedInt32Array,out:PackedInt32Array):
 for i in range(1,poly.size()-1):
  out.append(poly[0])
  out.append(poly[i])
  out.append(poly[i+1])

func bits(p:Vector3,planes:Array[Plane])->int:
 var result=0
 for plane in planes:
  result=(result<<1)|int(plane.is_point_over(p))
 return result<<6

# Display uses skeleton skinning and the same expanded world half-spaces as pose().
# One row per piece: two broad-phase bounds, then the 26 supporting planes.
var plane_texture:ImageTexture
var pixels=PackedFloat32Array()

func bind_display(cloth:MeshInstance3D):
 pixels.resize(28*4*shells.size())
 update_display()
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://FabricClip.gdshader")
 mat.set_shader_parameter("fabric",original.albedo_texture)
 mat.set_shader_parameter("cuts",plane_texture)
 cloth.material_override=mat

func update_display():
 var k=0
 for shell in shells:
  var tf:Transform3D=shell[0].global_transform
  var box:AABB=(tf*shell[2]).grow(.001)
  for corner in [box.position,box.end]:
   pixels[k]=corner.x
   pixels[k+1]=corner.y
   pixels[k+2]=corner.z
   k+=4
  for plane in shell[1]:
   var world:Plane=tf*plane
   pixels[k]=world.normal.x
   pixels[k+1]=world.normal.y
   pixels[k+2]=world.normal.z
   pixels[k+3]=world.d+.0006
   k+=4
 var image=Image.create_from_data(28,shells.size(),false,Image.FORMAT_RGBAF,pixels.to_byte_array())
 if plane_texture:plane_texture.update(image)
 else:plane_texture=ImageTexture.create_from_image(image)
