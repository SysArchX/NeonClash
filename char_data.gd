extends RefCounted
class_name CharData

# Roster built on the KayKit character set (same rig, same style, 76-95 clips).
# Every fighter uses the weapon that is in the hands; combat clips are real
# weapon swings, casts and shots from the pack (no fake punch while holding a blade).

const CLIP_SETS := {
	"one_hand": {
		"punch": {"clip": "1H_Melee_Attack_Slice_Horizontal", "speed": 3.0, "lock": 0.36},
		"kick": {"clip": "1H_Melee_Attack_Chop", "speed": 3.0, "lock": 0.40},
		"ranged": {"clip": "Throw", "speed": 2.4, "lock": 0.36},
		"super": {"clip": "1H_Melee_Attack_Stab", "speed": 2.2, "lock": 0.88},
	},
	"two_hand": {
		"punch": {"clip": "2H_Melee_Attack_Chop", "speed": 2.6, "lock": 0.44},
		"kick": {"clip": "2H_Melee_Attack_Slice", "speed": 2.8, "lock": 0.40},
		"ranged": {"clip": "Throw", "speed": 2.2, "lock": 0.38},
		"super": {"clip": "2H_Melee_Attack_Spin", "speed": 2.4, "lock": 0.88},
	},
	"dual": {
		"punch": {"clip": "Dualwield_Melee_Attack_Slice", "speed": 3.2, "lock": 0.34},
		"kick": {"clip": "Dualwield_Melee_Attack_Stab", "speed": 3.0, "lock": 0.38},
		"ranged": {"clip": "Throw", "speed": 2.6, "lock": 0.34},
		"super": {"clip": "Dualwield_Melee_Attack_Chop", "speed": 2.4, "lock": 0.88},
	},
	"caster": {
		"punch": {"clip": "1H_Melee_Attack_Stab", "speed": 3.0, "lock": 0.36},
		"kick": {"clip": "2H_Melee_Attack_Slice", "speed": 2.8, "lock": 0.40},
		"ranged": {"clip": "Spellcast_Shoot", "speed": 2.4, "lock": 0.38},
		"super": {"clip": "Spellcast_Raise", "speed": 2.2, "lock": 0.88},
	},
	"crossbow": {
		"punch": {"clip": "1H_Melee_Attack_Stab", "speed": 3.0, "lock": 0.36},
		"kick": {"clip": "1H_Melee_Attack_Chop", "speed": 3.0, "lock": 0.38},
		"ranged": {"clip": "1H_Ranged_Shoot", "speed": 2.6, "lock": 0.38},
		"super": {"clip": "1H_Ranged_Shooting", "speed": 2.0, "lock": 0.88},
	},
}

const LIST := [
	{
		"name": "CAVALEIRO", "role": "Guerreiro", "weapon": "Espada e Escudo", "weapon_kind": "steel",
		"model": "res://assets/chars/Knight.glb",
		"show": ["1H_Sword", "Round_Shield"],
		"extra": [],
		"clips": "one_hand",
		"damage": 26.0, "knock": 7.0, "range": 4.2, "hp": 210.0,
		"color": Color(0.62, 0.74, 0.95), "xp_cost": 0, "icon": "res://assets/icons/sword.png",
		"super_name": "Juramento de Aço",
		"skill": {"name": "Investida do Escudo", "type": "charge", "clip": "Block_Attack", "speed": 2.2, "cd": 6.0, "damage": 12.0, "knock": 9.0, "range": 3.4},
	},
	{
		"name": "BÁRBARO", "role": "Bruto", "weapon": "Machado Gigante", "weapon_kind": "heavy",
		"model": "res://assets/chars/Barbarian.glb",
		"show": ["2H_Axe"],
		"extra": [],
		"clips": "two_hand",
		"damage": 30.0, "knock": 10.0, "range": 4.4, "hp": 230.0,
		"color": Color(0.95, 0.55, 0.28), "xp_cost": 200, "icon": "res://assets/icons/sword.png",
		"super_name": "Tornado de Aço",
		"skill": {"name": "Grito de Guerra", "type": "roar", "clip": "Spellcast_Raise", "speed": 2.6, "cd": 7.0, "damage": 8.0, "knock": 9.5, "range": 3.6},
	},
	{
		"name": "MAGO", "role": "Mago", "weapon": "Cajado Arcano", "weapon_kind": "magic",
		"model": "res://assets/chars/Mage.glb",
		"show": ["2H_Staff"],
		"extra": [],
		"clips": "caster",
		"damage": 28.0, "knock": 6.0, "range": 5.2, "hp": 185.0,
		"color": Color(0.55, 0.50, 1.0), "xp_cost": 400, "icon": "res://assets/icons/chain.png",
		"super_name": "Meteoro Arcano",
		"skill": {"name": "Prisão de Gelo", "type": "freeze", "clip": "Spellcast_Raise", "speed": 2.8, "cd": 8.0, "damage": 10.0, "knock": 2.0, "range": 8.0},
	},
	{
		"name": "LADINO", "role": "Assassino", "weapon": "Adagas Gêmeas", "weapon_kind": "steel",
		"model": "res://assets/chars/Rogue.glb",
		"show": ["Knife", "Knife_Offhand"],
		"extra": [],
		"clips": "dual",
		"damage": 20.0, "knock": 4.0, "range": 3.7, "hp": 180.0,
		"color": Color(0.35, 0.90, 0.72), "xp_cost": 500, "icon": "res://assets/icons/sword.png",
		"super_name": "Dança das Lâminas",
		"skill": {"name": "Passo Sombrio", "type": "teleport", "clip": "Dualwield_Melee_Attack_Stab", "speed": 2.6, "cd": 6.0, "damage": 14.0, "knock": 6.0, "range": 9.0},
	},
	{
		"name": "ASSASSINO", "role": "Atirador", "weapon": "Besta e Adaga", "weapon_kind": "steel",
		"model": "res://assets/chars/Rogue_Hooded.glb",
		"show": ["1H_Crossbow", "Knife_Offhand"],
		"extra": [],
		"clips": "crossbow",
		"damage": 23.0, "knock": 6.0, "range": 4.0, "hp": 180.0,
		"color": Color(0.95, 0.42, 0.55), "xp_cost": 650, "icon": "res://assets/icons/blaster.png",
		"super_name": "Chuva de Bestas",
		"skill": {"name": "Tiro Certeiro", "type": "pierce", "clip": "1H_Ranged_Shoot", "speed": 2.6, "cd": 5.0, "damage": 16.0, "knock": 7.0, "range": 11.0},
	},
	{
		"name": "ESQ. GUERREIRO", "role": "Esqueleto", "weapon": "Espada Óssea", "weapon_kind": "steel",
		"model": "res://assets/chars/Skeleton_Warrior.glb",
		"show": [],
		"extra": [
			{"path": "res://assets/kaykit/weapons/Skeleton_Blade.gltf", "slot": "r", "type": "weapon"},
			{"path": "res://assets/kaykit/weapons/Skeleton_Shield_Small_A.gltf", "slot": "l", "type": "shield"},
		],
		"clips": "one_hand",
		"damage": 25.0, "knock": 7.0, "range": 4.2, "hp": 195.0,
		"color": Color(0.86, 0.88, 0.80), "xp_cost": 700, "icon": "res://assets/icons/sword.png",
		"super_name": "Lâmina da Morte",
		"skill": {"name": "Investida Sombria", "type": "charge", "clip": "Block_Attack", "speed": 2.2, "cd": 6.0, "damage": 12.0, "knock": 9.0, "range": 3.4},
	},
	{
		"name": "ESQ. MAGO", "role": "Esqueleto", "weapon": "Cajado Sombrio", "weapon_kind": "magic",
		"model": "res://assets/chars/Skeleton_Mage.glb",
		"show": [],
		"extra": [
			{"path": "res://assets/kaykit/weapons/Skeleton_Staff.gltf", "slot": "r", "type": "weapon"},
		],
		"clips": "caster",
		"damage": 27.0, "knock": 5.0, "range": 5.2, "hp": 175.0,
		"color": Color(0.72, 0.55, 0.98), "xp_cost": 800, "icon": "res://assets/icons/chain.png",
		"super_name": "Chamas Sombrias",
		"skill": {"name": "Explosão Sombria", "type": "blast", "clip": "Spellcast_Shoot", "speed": 2.4, "cd": 7.0, "damage": 15.0, "knock": 8.0, "range": 7.5},
	},
	{
		"name": "ESQ. LADINO", "role": "Esqueleto", "weapon": "Adaga Óssea", "weapon_kind": "steel",
		"model": "res://assets/chars/Skeleton_Rogue.glb",
		"show": [],
		"extra": [
			{"path": "res://assets/kaykit/weapons/Skeleton_Blade.gltf", "slot": "r", "type": "weapon", "scale": 0.72},
			{"path": "res://assets/kaykit/weapons/Skeleton_Blade.gltf", "slot": "l", "type": "offhand", "scale": 0.72},
		],
		"clips": "dual",
		"damage": 21.0, "knock": 5.0, "range": 3.7, "hp": 180.0,
		"color": Color(0.65, 0.80, 0.72), "xp_cost": 900, "icon": "res://assets/icons/sword.png",
		"super_name": "Dança dos Ossos",
		"skill": {"name": "Passo Sombrio", "type": "teleport", "clip": "Dualwield_Melee_Attack_Stab", "speed": 2.6, "cd": 6.0, "damage": 14.0, "knock": 6.0, "range": 9.0},
	},
	{
		"name": "ESQ. BRUTO", "role": "Esqueleto", "weapon": "Machado de Ossos", "weapon_kind": "heavy",
		"model": "res://assets/chars/Skeleton_Minion.glb",
		"show": [],
		"extra": [
			{"path": "res://assets/kaykit/weapons/Skeleton_Axe.gltf", "slot": "r", "type": "weapon"},
		],
		"clips": "two_hand",
		"damage": 29.0, "knock": 10.0, "range": 4.4, "hp": 215.0,
		"color": Color(0.90, 0.70, 0.35), "xp_cost": 1000, "icon": "res://assets/icons/fist.png",
		"super_name": "Tremor de Ossos",
		"skill": {"name": "Terremoto", "type": "quake", "clip": "Block_Attack", "speed": 2.2, "cd": 7.0, "damage": 16.0, "knock": 10.0, "range": 3.8},
	},
]

const THEME_NAMES := ["ENTARDECER", "INVERNO", "OUTONO", "NOITE"]

static func get_char(idx: int) -> Dictionary:
	return LIST[posmod(idx, LIST.size())]

static func clips_for(idx: int) -> Dictionary:
	var c: Dictionary = get_char(idx)
	return CLIP_SETS.get(c.clips, CLIP_SETS["one_hand"])

static func count() -> int:
	return LIST.size()
