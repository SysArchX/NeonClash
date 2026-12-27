extends RefCounted
class_name CharData

# Roster of human-proportion characters (original Neon Clash models).
# Combat clips come from each model's own animation list (punch-cross, kick-roundhouse, jump-2, backflip).

const CLIP_SETS := {
	"human": {
		"punch": {"clip": "punch-cross", "speed": 2.25, "lock": 0.50},
		"kick": {"clip": "kick-roundhouse", "speed": 1.85, "lock": 0.68},
		"ranged": {"clip": "punch-cross", "speed": 1.55, "lock": 0.52},
		"super": {"clip": "kick-roundhouse", "speed": 1.55, "lock": 0.88},
	},
}

const LIST := [
	{
		"name": "SAMURAI", "role": "Guerreiro", "weapon": "Katana", "weapon_kind": "steel",
		"model": "res://assets/chars/samurai.glb",
		"show": [], "extra": [], "clips": "human",
		"damage": 26.0, "knock": 7.0, "range": 4.2, "hp": 210.0,
		"color": Color(0.85, 0.78, 0.55), "xp_cost": 0, "icon": "res://assets/icons/sword.png",
		"super_name": "Corte Relâmpago",
		"skill": {"name": "Investida", "type": "charge", "clip": "punch-cross", "speed": 2.0, "cd": 6.0, "damage": 12.0, "knock": 9.0, "range": 3.4},
	},
	{
		"name": "ROBÔ", "role": "Bruto", "weapon": "Punhos", "weapon_kind": "steel",
		"model": "res://assets/chars/robot.glb",
		"show": [], "extra": [], "clips": "human",
		"damage": 22.0, "knock": 9.0, "range": 3.6, "hp": 230.0,
		"color": Color(0.62, 0.68, 0.78), "xp_cost": 200, "icon": "res://assets/icons/fist.png",
		"super_name": "Punho de Ferro",
		"skill": {"name": "Grito de Guerra", "type": "roar", "clip": "kick-roundhouse", "speed": 2.0, "cd": 7.0, "damage": 8.0, "knock": 9.5, "range": 3.6},
	},
	{
		"name": "ANDROIDE", "role": "Mago", "weapon": "Correntes", "weapon_kind": "magic",
		"model": "res://assets/chars/android.glb",
		"show": [], "extra": [], "clips": "human",
		"damage": 24.0, "knock": 6.0, "range": 4.6, "hp": 190.0,
		"color": Color(0.30, 0.85, 0.95), "xp_cost": 400, "icon": "res://assets/icons/chain.png",
		"super_name": "Pulso de Energia",
		"skill": {"name": "Prisão", "type": "freeze", "clip": "punch-cross", "speed": 2.0, "cd": 8.0, "damage": 10.0, "knock": 2.0, "range": 8.0},
	},
	{
		"name": "NINJA", "role": "Assassino", "weapon": "Kunai", "weapon_kind": "steel",
		"model": "res://assets/chars/girl.glb",
		"show": [], "extra": [], "clips": "human",
		"damage": 20.0, "knock": 11.0, "range": 4.0, "hp": 180.0,
		"color": Color(0.95, 0.40, 0.60), "xp_cost": 600, "icon": "res://assets/icons/sword.png",
		"super_name": "Vendaval",
		"skill": {"name": "Passo Sombrio", "type": "teleport", "clip": "kick-roundhouse", "speed": 2.0, "cd": 6.0, "damage": 14.0, "knock": 6.0, "range": 9.0},
	},
	{
		"name": "SOLDADO", "role": "Atirador", "weapon": "Blaster", "weapon_kind": "steel",
		"model": "res://assets/chars/soldier.glb",
		"show": [], "extra": [], "clips": "human",
		"damage": 28.0, "knock": 8.0, "range": 5.0, "hp": 200.0,
		"color": Color(0.78, 0.62, 0.32), "xp_cost": 800, "icon": "res://assets/icons/blaster.png",
		"super_name": "Tiro de Canhão",
		"skill": {"name": "Tiro Certeiro", "type": "pierce", "clip": "punch-cross", "speed": 2.0, "cd": 5.0, "damage": 16.0, "knock": 7.0, "range": 11.0},
	},
]

const THEME_NAMES := ["ENTARDECER", "INVERNO", "OUTONO", "NOITE"]

static func get_char(idx: int) -> Dictionary:
	return LIST[posmod(idx, LIST.size())]

static func clips_for(idx: int) -> Dictionary:
	var c: Dictionary = get_char(idx)
	return CLIP_SETS.get(c.clips, CLIP_SETS["human"])

static func count() -> int:
	return LIST.size()
