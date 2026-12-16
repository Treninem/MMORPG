extends RefCounted

const ART="res://Ресурсы игры/Интерфейс/Предметы/"
const IDS=["health","mana","bread","meat","herb","ore","sword","blade","staff","fiber","bone","wood"]
static var cache:Dictionary={}

static func get_icon(id:String)->Texture2D:
 if id.length()>64 or not id.is_valid_identifier():return null
 if not cache.has(id):
  var source=ART+id+".webp"
  if not ResourceLoader.exists(source):source=ART+id+".svg"
  if not ResourceLoader.exists(source):return null
  if cache.size()>=256:cache.erase(cache.keys()[0])
  cache[id]=load(source)
 return cache[id]
