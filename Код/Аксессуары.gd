extends RefCounted

# Disk keys were shipped with rings. Keeping them avoids a save migration.
const SLOTS: Array[String] = ["ring_1", "ring_2"]
const RINGS=preload("res://Код/Кольца.gd")
const KIND_NAMES: Dictionary = {
 "ring": "Кольцо",
 "bracelet": "Браслет",
 "necklace": "Цепочка",
}
# Add new production accessories here: id -> {kind, title, icon}.
const ITEMS: Dictionary = {}
# Test fixture definitions live in the regression script, not the game catalogue.
static var _checks: Dictionary = {}

static func set_test_catalog(fixtures: Dictionary) -> void:
 if "--test-ui" in OS.get_cmdline_user_args() and "--test-accessories" in OS.get_cmdline_user_args():
  _checks=fixtures.duplicate(true)

static func _entry(id:String) -> Dictionary:
 return ITEMS.get(id,_checks.get(id,{}))

static func _kind(id:String) -> String:
 if RINGS.NAMES.has(id):return "ring"
 return _entry(id).get("kind","")

static func contains(id:String) -> bool:
 return KIND_NAMES.has(_kind(id))

static func ids() -> Array:
 var result:=RINGS.NAMES.keys()
 for catalog in [ITEMS,_checks]:
  for id in catalog:
   if contains(id) and not result.has(id):result.append(id)
 return result

static func title(id:String) -> String:
 return RINGS.NAMES.get(id,_entry(id).get("title",""))

static func icon(id:String) -> Texture2D:
 return RINGS.ICONS.get(id,_entry(id).get("icon"))

static func kind_name(id:String) -> String:
 return KIND_NAMES.get(_kind(id),"")

static func worn_slot(equipment:Dictionary,id:String) -> String:
 for slot in SLOTS:
  if equipment.get(slot,"")==id:return slot
 return ""

static func free_slot(equipment:Dictionary) -> String:
 for slot in SLOTS:
  if equipment.get(slot,"")=="":return slot
 return ""
