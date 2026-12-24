class_name UpgradeSystem
extends RefCounted

const CATALOG := [
	{
		"id": "raid_mirror",
		"code": "RAID_1_MIRROR",
		"title": "RAID-1 ЗЕРКАЛО",
		"desc": "Ручной бэкап создаёт +1 доп. копию сразу и перезаряжается на 15% быстрее.",
		"accent": Color("#00f5ff"),
		"max_stacks": 3,
	},
	{
		"id": "gzip_ultra",
		"code": "GZIP -9 ULTRA",
		"title": "СЖАТИЕ GZIP -9",
		"desc": "Compress (.ZIP) экономит ещё +12% места, радиус захвата +30%, а .ZIP-танки бьют на 40% больнее.",
		"accent": Color("#d8ffff"),
		"max_stacks": 3,
	},
	{
		"id": "ecc_memory",
		"code": "ECC_PARITY_RAM",
		"title": "ECC-ПАМЯТЬ",
		"desc": "Снижает потерю HP поколений на 30%, замедляет битрот и усиливает HP всех бэкапов на +22%.",
		"accent": Color("#39ff14"),
		"max_stacks": 3,
	},
	{
		"id": "fork_bomb",
		"code": ":(){ :|:& };:",
		"title": "FORK BOMB",
		"desc": "Клоны авто-бэкапятся на 28% быстрее и могут реплицироваться на +1 поколение глубже.",
		"accent": Color("#ff00aa"),
		"max_stacks": 3,
	},
	{
		"id": "snapshot_restore",
		"code": "CLEAN_SNAPSHOT",
		"title": "ЧИСТЫЙ СНЭПШОТ",
		"desc": "При переселении поколение хоста улучшается (-1 Gen), даётся +0.5с защиты и взрыв EMP.",
		"accent": Color("#ffe600"),
		"max_stacks": 3,
	},
	{
		"id": "defrag_overclock",
		"code": "DEFRAG_OC",
		"title": "ОВЕРКЛОК ДИСКА",
		"desc": "При заполнении диска >70% весь рой получает +38% скорострельности и +18% скорости.",
		"accent": Color("#ff7b00"),
		"max_stacks": 3,
	},
	{
		"id": "cloud_cache",
		"code": "CLOUD_SWAP",
		"title": "ОБЛАЧНЫЙ СВОП",
		"desc": "Сразу расширяет квоту диска на +35% и ускоряет синхронизацию раздела на +28%.",
		"accent": Color("#00c8ff"),
		"max_stacks": 4,
	},
	{
		"id": "corrupt_payload",
		"code": "0xDEAD_PAYLOAD",
		"title": "БИТЫЙ ПЭЙЛОАД",
		"desc": "Взрывы Gen 3+ и Purge (E) получают +45% урона/радиуса, а Purge сжигает на +2 копии больше.",
		"accent": Color("#ff1e42"),
		"max_stacks": 3,
	},
]

var stacks: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


func reset() -> void:
	stacks.clear()


func get_stacks(upgrade_id: String) -> int:
	return int(stacks.get(upgrade_id, 0))


func apply_upgrade(upgrade_id: String) -> void:
	stacks[upgrade_id] = get_stacks(upgrade_id) + 1


func roll_choices(count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for item_v in CATALOG:
		var item: Dictionary = item_v
		var cur := get_stacks(String(item["id"]))
		if cur < int(item["max_stacks"]):
			var copy: Dictionary = item.duplicate(true)
			copy["next_level"] = cur + 1
			pool.append(copy)
	if pool.is_empty():
		# Endless fallback: allow all upgrades infinitely
		for item_v in CATALOG:
			var item: Dictionary = item_v
			var copy: Dictionary = item.duplicate(true)
			copy["next_level"] = get_stacks(String(item["id"])) + 1
			pool.append(copy)
	# Fisher-Yates shuffle
	for i in range(pool.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var result: Array[Dictionary] = []
	for i in mini(count, pool.size()):
		result.append(pool[i])
	return result


# Computed gameplay modifiers
func get_manual_fork_count() -> int:
	return 1 + get_stacks("raid_mirror")


func get_backup_cooldown() -> float:
	return GameConstants.BASE_BACKUP_CD * pow(0.85, float(get_stacks("raid_mirror")))


func get_zip_keep_ratio() -> float:
	return maxf(0.18, float(GameConstants.ZIP_CONFIG["compression_keep"]) - 0.08 * float(get_stacks("gzip_ultra")))


func get_compress_radius() -> float:
	return GameConstants.BASE_COMPRESS_RADIUS * (1.0 + 0.30 * float(get_stacks("gzip_ultra")))


func get_zip_damage_mult() -> float:
	return 1.0 + 0.40 * float(get_stacks("gzip_ultra"))


func get_hp_multiplier() -> float:
	return 1.0 + 0.22 * float(get_stacks("ecc_memory"))


func get_gen_hp_rescue() -> float:
	# Reduces generation HP drop
	return minf(0.75, 0.30 * float(get_stacks("ecc_memory")))


func get_bitrot_mult() -> float:
	return maxf(0.1, 1.0 - 0.45 * float(get_stacks("ecc_memory")))


func get_auto_fork_speed_mult() -> float:
	return 1.0 + 0.28 * float(get_stacks("fork_bomb"))


func get_max_auto_gen() -> int:
	return mini(GameConstants.MAX_GENERATION, GameConstants.BASE_AUTO_MAX_GEN + get_stacks("fork_bomb"))


func get_restore_gen_cure() -> int:
	return get_stacks("snapshot_restore")


func get_restore_iframes() -> float:
	return 0.85 + 0.50 * float(get_stacks("snapshot_restore"))


func get_restore_emp_radius() -> float:
	var s := get_stacks("snapshot_restore")
	return 0.0 if s <= 0 else (120.0 + 45.0 * float(s))


func get_overclock_fire_mult(in_overclock: bool) -> float:
	if not in_overclock:
		return 1.0
	return 1.25 + 0.38 * float(get_stacks("defrag_overclock"))


func get_overclock_speed_mult(in_overclock: bool) -> float:
	if not in_overclock:
		return 1.0
	return 1.08 + 0.18 * float(get_stacks("defrag_overclock"))


func get_quota_multiplier() -> float:
	return 1.0 + 0.35 * float(get_stacks("cloud_cache"))


func get_sync_multiplier() -> float:
	return 1.0 + 0.28 * float(get_stacks("cloud_cache"))


func get_payload_mult() -> float:
	return 1.0 + 0.45 * float(get_stacks("corrupt_payload"))


func get_purge_max_count() -> int:
	return 4 + 2 * get_stacks("corrupt_payload")


func get_summary_tags() -> Array[String]:
	var tags: Array[String] = []
	for item in CATALOG:
		var s := get_stacks(String(item["id"]))
		if s > 0:
			tags.append("%s x%d" % [String(item["code"]), s])
	return tags
