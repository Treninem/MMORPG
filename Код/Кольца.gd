extends RefCounted

const SLOTS: Array[String] = ["ring_1", "ring_2"]
const NAMES := {
 "ring_red_inlay": "Кольцо с красной вставкой",
 "ring_triangular": "Кольцо с треугольной вставкой",
}
const ICONS := {
 "ring_red_inlay": preload("res://Ресурсы CC0/Кольца Wenrexa/268.png"),
 "ring_triangular": preload("res://Ресурсы CC0/Кольца Wenrexa/269.png"),
}

static func worn_slot(equipment: Dictionary, id: String) -> String:
 for slot in SLOTS:
  if equipment.get(slot, "") == id:
   return slot
 return ""

static func free_slot(equipment: Dictionary) -> String:
 for slot in SLOTS:
  if equipment.get(slot, "") == "":
   return slot
 return ""
