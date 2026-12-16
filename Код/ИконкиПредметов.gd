extends RefCounted

const ART="res://Ресурсы игры/Интерфейс/Предметы/"
const IDS=["health","mana","bread","meat","herb","ore","sword","blade","staff","fiber","bone","wood"]
static var cache:Dictionary={}

static func get_icon(id:String)->Texture2D:
 if id not in IDS:return null
 if not cache.has(id):
  var source=ART+id+".webp"
  if not ResourceLoader.exists(source):source=ART+id+".svg"
  cache[id]=load(source) if ResourceLoader.exists(source) else null
 return cache[id]
