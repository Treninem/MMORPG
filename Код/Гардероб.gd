extends RefCounted

const ROOT="res://Ресурсы игры/Одежда/"
const SLOTS=["head","torso","hands","legs","feet"]
const IDS=["ranger_hood","ranger_coat","ranger_bracers","ranger_legs","ranger_boots"]
const NAMES=["Капюшон следопыта","Куртка следопыта","Наручи следопыта","Штаны следопыта","Сапоги следопыта"]
const ARMOR=[2.,5.,2.,3.,2.]
const COST=[{"fiber":1},{"fiber":2,"ore":1},{"fiber":1,"ore":1},{"fiber":2},{"fiber":1,"ore":1}]
const ICON_PARTS=["Ranger_Head_Hood","Ranger_Body","Ranger_Arms_Bracer","Ranger_Legs","Ranger_Feet_Boots"]
const BASE=[[],["Peasant_Body"],["Peasant_Arms"],["Peasant_Legs"],["Peasant_Feet"]]
const RANGER=[["Ranger_Head_Hood"],["Ranger_Body","Ranger_Body_Belts"],["Ranger_Arms","Ranger_Arms_Bracer"],["Ranger_Legs"],["Ranger_Feet_Boots"]]
const CLOTH_SLOTS=["torso","legs","hands","feet"]
const CLOTH_NAMES=["Исходный","Светлый лён","Дымчатый","Ореховый","Оливковый","Хвойный","Синий","Сливовый","Кирпичный","Угольный"]
const CLOTH_DYES=[
 Color.WHITE,Color("d9d4c3"),Color("a7aeb7"),Color("bf916a"),Color("a6a76c"),
 Color("769785"),Color("809fce"),Color("ac83a9"),Color("cf8271"),Color("777681")]
static var dye_materials:Dictionary={}

static func dye_for(part:String,clothes:Dictionary)->int:
 var slot={"Peasant_Body":"torso","Peasant_Legs":"legs","Peasant_Arms":"hands","Peasant_Feet":"feet"}.get(part,"")
 return clampi(int(clothes.get(slot,0)),0,CLOTH_DYES.size()-1)

static func tint_piece(mesh:MeshInstance3D,part:String,clothes:Dictionary):
 var idx=dye_for(part,clothes)
 mesh.set_meta("starter_dye",idx)
 if idx==0:return
 for i in mesh.mesh.get_surface_count():
  var mat=mesh.get_active_material(i)
  if not mat is StandardMaterial3D:continue
  var key=str(mat.get_instance_id())+":"+str(idx)
  if not dye_materials.has(key):
   var copy=mat.duplicate() as StandardMaterial3D
   copy.albedo_color=mat.albedo_color*CLOTH_DYES[idx]
   dye_materials[key]=copy
  mesh.set_surface_override_material(i,dye_materials[key])

static var head_meshes:Dictionary={}

static func protection(equipped:Dictionary)->float:
 var armor=0.
 for i in IDS.size():
  if equipped.get(SLOTS[i],"")==IDS[i]:armor+=ARMOR[i]
 return armor

static func scene_list(female:bool,equipped:Dictionary)->Array[String]:
 var list:Array[String]=[]
 var sex="Female_" if female else "Male_"
 for i in SLOTS.size():
  var parts=RANGER[i] if equipped.get(SLOTS[i],"")==IDS[i] else BASE[i]
  for part in parts:list.append(ROOT+sex+part+".gltf")
 return list

static func head_from(female:bool,arms:bool)->Mesh:
 var key=("Female" if female else "Male")+("HeadArms" if arms else "Head")
 if head_meshes.has(key):return head_meshes[key]
 var path="res://Ресурсы игры/Долина/"+key+".gltf"
 if not ResourceLoader.exists(path):return null
 var scene=load(path).instantiate()
 for n in scene.find_children("*","MeshInstance3D",true,false):
  if str(n.name).to_lower().begins_with("superhero_"):
   head_meshes[key]=n.mesh
   break
 scene.free()
 return head_meshes.get(key)

static func apply(model:Node3D,female:bool,equipped:Dictionary,clothes:Dictionary={})->bool:
 var rig=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var base:MeshInstance3D
 for node in model.find_children("*","MeshInstance3D",true,false):
  if str(node.name).to_lower().begins_with("superhero_"):
   base=node as MeshInstance3D
   break
 if not base:return false
 var scenes=scene_list(female,equipped)
 for path in scenes:
  if not ResourceLoader.exists(path):return false
 var arms=not female and equipped.get("hands","")!="ranger_bracers"
 if not base.has_meta("head_only") or base.get_meta("head_only")!=arms:
  var face=head_from(female,arms)
  if not face:return false
  var mat=base.get_active_material(0)
  base.mesh=face
  base.set_surface_override_material(0,mat)
  base.set_meta("head_only",arms)
 for node in rig.get_children():
  if node.has_meta("wardrobe_piece"):
   rig.remove_child(node)
   node.queue_free()
 var hair=rig.get_node_or_null("ГардеробВолос")
 if hair:
  for child in hair.get_children():
   if child is Node3D:child.visible=equipped.get("head","")!="ranger_hood"
 for path in scenes:
  var source=(load(path) as PackedScene).instantiate()
  for m in source.find_children("*","MeshInstance3D",true,false):
   m.owner=null
   m.get_parent().remove_child(m)
   rig.add_child(m)
   m.skeleton=m.get_path_to(rig)
   m.set_meta("wardrobe_piece",true)
   tint_piece(m,path.get_file().get_basename().trim_prefix("Female_" if female else "Male_"),clothes)
   m.layers=base.layers
  source.free()
 return true
