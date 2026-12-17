extends Node3D
const UNIT:=1.4
const START:=Vector3(-1.5,0.,-3.5)*UNIT
const POCKET:=Vector3(-5.5,0.,-3.5)*UNIT
const EXIT:=Vector3(-7.,0.,-3.)*UNIT
const BRIDGE:=Vector3(-1.5,0.,2.5)*UNIT
const ROCK=preload("res://Ресурсы игры/rocky_terrain_02_diff_1k.jpg")
const FLAGSTONE=preload("res://Ресурсы игры/cobblestone_floor_01_diff_1k.jpg")
const TIMBER=preload("res://Код/ДоскиБрода.gdshader")
const WATER=preload("res://Код/Река.gdshader")
const HERO=preload("res://Ресурсы игры/mini/character-human.glb")
const FRAME=preload("res://Ресурсы игры/mini/wood-support.glb")
var cave:StandardMaterial3D
var cut_stone:StandardMaterial3D
var rock_face:StandardMaterial3D
var wet_wood:ShaderMaterial
var water:ShaderMaterial
var records:Array=[]
var portal:Node3D
var walkable:Dictionary={}

func _ready():
 records=JSON.parse_string(FileAccess.get_file_as_string("res://ГротПлан.json"))
 setup_materials()
 fit_layout()

func stone(tex:Texture2D,c:Color,repeat:float)->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_texture=tex
 m.albedo_color=c
 m.roughness=.92
 m.uv1_triplanar=true
 m.uv1_world_triplanar=true
 m.uv1_scale=Vector3.ONE*repeat
 return m

func setup_materials():
 cave=stone(FLAGSTONE,Color("9d9a98"),.77)
 cut_stone=stone(FLAGSTONE,Color("938983"),.77)
 rock_face=stone(FLAGSTONE,Color("64636c"),.57)
 wet_wood=ShaderMaterial.new()
 wet_wood.shader=TIMBER
 wet_wood.set_shader_parameter("tint",Color("806443"))
 water=ShaderMaterial.new()
 water.shader=WATER

func cube(p:Vector3,extent:Vector3,mat:Material,solid:=false,role:="geometry"):
 var visual:=MeshInstance3D.new()
 var shape:=BoxMesh.new()
 shape.size=extent
 visual.mesh=shape
 visual.position=p
 visual.material_override=mat
 add_child(visual)
 if solid:collider(p,extent,role)

func collider(p:Vector3,extent:Vector3,role:String):
 var shape:=BoxShape3D.new()
 shape.size=extent
 var body:=StaticBody3D.new()
 body.set_meta("role",role)
 var col:=CollisionShape3D.new()
 col.shape=shape
 body.add_child(col)
 add_child(body)
 body.position=p
 if role!="wall":walkable[Vector2i(floori(p.x/UNIT),floori(p.z/UNIT))]=true

func dock(p:Vector3,role:String):
 for i in 5:
  cube(p+Vector3(0.,-.07,(float(i)-2.)*.195*UNIT),Vector3(.989*UNIT,.14,.181*UNIT),wet_wood)
 # Match the entire deck outline. The visible narrow board gaps cannot catch the capsule.
 collider(p+Vector3.DOWN*.075,Vector3(UNIT,.15,UNIT),role)

func fit_layout():
 var basin:=MeshInstance3D.new()
 var quad:=PlaneMesh.new()
 quad.size=Vector2(14.,10.)*UNIT
 basin.mesh=quad
 basin.material_override=water
 add_child(basin)
 basin.position.y=-.48*UNIT
 for row:Dictionary in records:
  var key:=str(row.name)
  var t:Array=row.transform
  var p:=Vector3(t[9],t[10],t[11])*UNIT
  if key.begins_with("Dock_"):dock(p,"borrowed_deck")
  elif key.begins_with("DockPost"):cube(p+Vector3.DOWN*.24,Vector3(.14,.55,.14)*UNIT,wet_wood)
  elif key.begins_with("Floor_") or key.begins_with("Stash_") or key.begins_with("CaveFloor_"):
   var chosen:=cave if key.begins_with("CaveFloor_") else cut_stone
   cube(p+Vector3.DOWN*.22,Vector3(.991*UNIT,.44,.991*UNIT),chosen)
   collider(p+Vector3.DOWN*.22,Vector3(UNIT,.44,UNIT),"pocket" if key.begins_with("Stash_") else "shore")
 dock(BRIDGE,"adapter_link")
 cave_rims()
 portal=FRAME.instantiate() as Node3D
 add_child(portal)
 portal.position=EXIT+Vector3.RIGHT*.12
 portal.rotation.y=PI/2.
 portal.scale=Vector3.ONE*2.35
 var timber_frame:=stone(FLAGSTONE,Color("706055"),.58)
 for mesh:MeshInstance3D in portal.find_children("*","MeshInstance3D",true,false):mesh.material_override=timber_frame
 var label:=Label3D.new()
 label.text="↑  Выход"
 label.font_size=24
 label.outline_size=8
 label.modulate=Color("e8c591")
 label.pixel_size=.009
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 portal.add_child(label)
 label.position=Vector3(0,1.25,0)

func cave_rims():
 # Base silhouettes are derived from the source chamber boundary; the original wall meshes aren't used.
 cube(Vector3(0,1.,-5.)*UNIT,Vector3(14.,2.,.34)*UNIT,rock_face,true,"wall")
 cube(Vector3(7.,.85,0)*UNIT,Vector3(.35,1.7,10.)*UNIT,rock_face,true,"wall")
 cube(Vector3(0,.27,5.)*UNIT,Vector3(14.,.54,.34)*UNIT,rock_face,true,"wall")
 # Two pieces leave the west arch at the source's (-7, -3) doorway.
 cube(Vector3(-7.,.85,-4.55)*UNIT,Vector3(.38,1.7,.9)*UNIT,rock_face,true,"wall")
 cube(Vector3(-7.,.85,1.5)*UNIT,Vector3(.38,1.7,7.)*UNIT,rock_face,true,"wall")
 var pillars=[Vector2(-6.86,-4.14),Vector2(-6.84,-1.82),Vector2(-3.65,-4.86),Vector2(1.43,-4.85),Vector2(6.76,-1.79),Vector2(6.78,2.1)]
 for p:Vector2 in pillars:
  cube(Vector3(p.x,.92,p.y)*UNIT,Vector3(.38,1.84,.5)*UNIT,cave)
  cube(Vector3(p.x,1.86,p.y)*UNIT,Vector3(.48,.16,.59)*UNIT,rock_face)
 var slab:=stone(ROCK,Color("85808a"),.85)
 for i in 12:
  var x:float=-6.55+i*1.18
  var h:float=.15+float(i%3)*.10
  cube(Vector3(x,1.92+h*.5,-4.99)*UNIT,Vector3(.79,h,.32)*UNIT,slab)

