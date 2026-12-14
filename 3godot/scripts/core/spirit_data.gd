class_name SpiritData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export var blurb: String = ""
@export var cooldown: float = 1.1
@export var damage: int = 1
## bolt：远程。slash：强化近战。melee：普通攻击。
@export var kind: StringName = &"bolt"
@export var tint: Color = Color(0.624, 0.816, 0.863, 1)
## main：主战技，没有次数。sub：副战技，次数在休息点恢复。
@export var role: StringName = &"sub"
@export var uses_max := 0
