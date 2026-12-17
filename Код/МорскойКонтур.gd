extends RefCounted

# Derived from the user trace at 5100 m / 1080 pixels. Positive distance is sea.
const FIELD=preload("res://Код/МорскойКонтур.res")
const ORIGIN:=Vector2(-448.,-28.)
const SIZE:=Vector2i(584,421)
const STEP:=4.
const LOWER:=Vector2(-387.,33.)
const UPPER:=Vector2(1823.,1591.)
static var _samples:PackedFloat32Array

static func signed_distance(x:float,z:float)->float:
 var q:Vector2=(Vector2(x,z)-ORIGIN)/STEP
 if q.x<0. or q.y<0. or q.x>SIZE.x-1 or q.y>SIZE.y-1:return -64.
 if _samples.is_empty():_samples=FIELD.get_image().get_data().to_float32_array()
 var i:=mini(floori(q.x),SIZE.x-2)
 var j:=mini(floori(q.y),SIZE.y-2)
 var k:=j*SIZE.x+i
 return lerpf(lerpf(_samples[k],_samples[k+1],q.x-i),lerpf(_samples[k+SIZE.x],_samples[k+SIZE.x+1],q.x-i),q.y-j)

static func wet(x:float,z:float)->bool:
 return signed_distance(x,z)>=0.

static func maybe_chunk(key:Vector2i)->bool:
 var lo:=Vector2(key*100)
 var hi:=lo+Vector2(100.,100.)
 return hi.x>=LOWER.x and lo.x<=UPPER.x and hi.y>=LOWER.y and lo.y<=UPPER.y

static func bind(mat:ShaderMaterial)->void:
 mat.set_shader_parameter("coast_distance_field",FIELD)
 mat.set_shader_parameter("coast_grid_origin",ORIGIN)
 mat.set_shader_parameter("coast_grid_size",Vector2(SIZE))
 mat.set_shader_parameter("coast_grid_step",STEP)
