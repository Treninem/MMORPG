extends RefCounted
const Pins=preload("res://Код/ЗначкиУзлов.gd")
const ART="res://Ресурсы игры/Интерфейс/Медальоны/"
const PARTS=[
 '<path d="M16 48 46 12 53 9 51 18 26 50Z" fill="#ede1ba"/><path d="M14 37 32 52M15 49 9 56" stroke="#f6ad56" stroke-width="4"/>',
 '<path d="M33 8Q53 25 51 40 48 57 31 56 14 55 15 42 13 32 24 23 22 33 29 36 36 26 33 8Z" fill="#ffb452"/><path d="M32 29Q44 41 36 50 21 51 26 40Z" fill="#fff4b1"/>',
 '<path d="M32 8 52 15 49 38Q46 51 32 57 18 51 15 38L12 15Z" fill="#86b997"/><path d="M32 17 43 21 41 36 32 46 23 36 21 21Z" fill="#2f604d" stroke="#e0e9b5" stroke-width="3"/><path d="M32 22V42" stroke="#fff0c7" stroke-width="3"/>',
 '<path d="M7 25h34V13l17 19-17 19V39H14M8 35h15M12 48h16" fill="none" stroke="#f6d692" stroke-width="5" stroke-linejoin="round"/>',
 '<path d="M15 29h13V16h9v13h13v9H37v13h-9V38H15Z" fill="#f3ffda" stroke="#66c9ac" stroke-width="4"/>'
]
const COLORS=["864346","ac432e","395d58","766043","336e63"]
static var tex:Dictionary={}
static var node_tex:Dictionary={}
static var atlas_pages:Dictionary={}
const REFINED_IDS:=[0,2,7,57]
static var refined:Dictionary={}
static var tree_portraits:Dictionary={}
static func refined_icon(id:int)->Texture2D:
 if id not in REFINED_IDS:return null
 if not refined.has(id):
  var source=ART+"Гравюры/skill_"+str(id)+".png"
  refined[id]=load(source) if ResourceLoader.exists(source) else null
 return refined[id]
static func atlas_icon(id:int)->Texture2D:
 # The 1,000-node graph has sparse stable IDs: the last atlas tile used is 1005.
 if not Pins.NODE.has(id):return null
 if node_tex.has(id):return node_tex[id]
 var page:int=floori(id/256.)
 if not atlas_pages.has(page):
  var source=ART+"Атлас_"+str(page)+".png"
  atlas_pages[page]=load(source) if ResourceLoader.exists(source) else null
 var raster:Texture2D=atlas_pages[page]
 if raster==null:return null
 var pos:int=id%256
 var tex_atlas=AtlasTexture.new()
 tex_atlas.atlas=raster
 tex_atlas.region=Rect2((pos%16)*72,floori(pos/16.)*72,72,72)
 tex_atlas.filter_clip=true
 node_tex[id]=tex_atlas
 return tex_atlas
static func tree_icon(id:int)->Texture2D:
 if id<0:return null
 if tree_portraits.has(id):return tree_portraits[id]
 var tile:=refined_icon(id)
 if not tile:
  var source:=ART+"Гравюры/node_"+str(id)+".png"
  tile=load(source) if ResourceLoader.exists(source) else atlas_icon(id)
 tree_portraits[id]=tile
 return tile
static func get_icon(id:int)->Texture2D:
 if id==2 or id<0 or id>5:return null
 if tex.has(id):return tex[id]
 var tile=tree_icon(id)
 if tile:
  tex[id]=tile
  return tile
 var icon=ART+Pins.key(id)+".png"
 if ResourceLoader.exists(icon):
  tex[id]=load(icon)
  return tex[id]
 var i=id if id<2 else id-1
 var svg='<svg width="64" height="64" xmlns="http://www.w3.org/2000/svg"><defs><linearGradient id="a" x2="0" y2="1"><stop stop-color="#161420"/><stop offset="1" stop-color="#'+COLORS[i]+'"/></linearGradient></defs><rect x="1" y="1" width="62" height="62" rx="5" fill="url(#a)"/><path d="M3 47 20 64M46 1 62 18M30 63 63 30" stroke="#f1c379" stroke-opacity=".23" stroke-width="2"/>'+PARTS[i]+'</svg>'
 var image=Image.new()
 if image.load_svg_from_string(svg)!=OK:return null
 tex[id]=ImageTexture.create_from_image(image)
 return tex[id]
