class_name UpgradeSystem
extends RefCounted

signal synergy_unlocked(synergy: Dictionary)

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

const SYNERGIES := [
	{
		"id": "botnet_worm",
		"code": "BOTNET://WORM",
		"title": "ЧЕРВЬ БОТНЕТА",
		"requires": ["raid_mirror", "fork_bomb"],
		"desc": "Убитые враги превращаются в твоих Gen 3-клонов, а бэкапы бьют цепной реакцией!",
		"accent": Color("#39ff14"),
	},
	{
		"id": "zip_bomb_42",
		"code": "42.ZIP_BOMB",
		"title": "ЗИП-БОМБА 42.ZIP",
		"requires": ["gzip_ultra", "corrupt_payload"],
		"desc": "Гибель .ZIP-танка вызывает мега-взрыв на пол-экрана и выплёвывает 5 бешеных Gen 3 копий!",
		"accent": Color("#d8ffff"),
	},
	{
		"id": "raid5_immortal",
		"code": "RAID-5_IMMORTAL",
		"title": "БЕССМЕРТНЫЙ RAID-5",
		"requires": ["snapshot_restore", "ecc_memory"],
		"desc": "Каждое переселение полностью лечит новый хост до 100% HP и даёт 3с энергетический щит!",
		"accent": Color("#ffe600"),
	},
	{
		"id": "swapfile_overdrive",
		"code": "SWAP_OVERDRIVE",
		"title": "СВОП-ОВЕРДРАЙВ",
		"requires": ["defrag_overclock", "cloud_cache"],
		"desc": "При >80% диска враги замедляются на 35%, а весь рой стреляет пробивными лазерами!",
		"accent": Color("#ff7b00"),
	},
]

var stacks: Dictionary = {}
var active_synergies: Array[String] = []
var active_class_id: String = "theoria_bak"
var bios_levels: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


func reset(class_id: String = "theoria_bak", p_bios_levels: Dictionary = {}) -> void:
	stacks.clear()
	active_synergies.clear()
	active_class_id = class_id
	bios_levels = p_bios_levels.duplicate()


func get_bios(id: String) -> int:
	return int(bios_levels.get(id, 0))


func get_stacks(upgrade_id: String) -> int:
	return int(stacks.get(upgrade_id, 0))


func has_synergy(syn_id: String) -> bool:
	return active_synergies.has(syn_id)


func apply_upgrade(upgrade_id: String) -> void:
	stacks[upgrade_id] = get_stacks(upgrade_id) + 1
	_check_synergies()


func _check_synergies() -> void:
	for syn_v in SYNERGIES:
		var syn: Dictionary = syn_v
		var sid := String(syn["id"])
		if active_synergies.has(sid):
			continue
		var reqs: Array = syn["requires"]
		var met := true
		for r in reqs:
			if get_stacks(String(r)) <= 0:
				met = false
				break
		if met:
			active_synergies.append(sid)
			synergy_unlocked.emit(syn)


func get_choice_count() -> int:
	return 3 + mini(1, get_bios("bios_choices"))


func roll_choices(count: int = -1) -> Array[Dictionary]:
	var target_count := get_choice_count() if count <= 0 else count
	var pool: Array[Dictionary] = []
	for item_v in CATALOG:
		var item: Dictionary = item_v
		var cur := get_stacks(String(item["id"]))
		if cur < int(item["max_stacks"]):
			var copy: Dictionary = item.duplicate(true)
			copy["next_level"] = cur + 1
			copy["synergy_hint"] = _get_synergy_hint_for(String(item["id"]))
			pool.append(copy)
	if pool.is_empty():
		for item_v in CATALOG:
			var item: Dictionary = item_v
			var copy: Dictionary = item.duplicate(true)
			copy["next_level"] = get_stacks(String(item["id"])) + 1
			copy["synergy_hint"] = ""
			pool.append(copy)
	for i in range(pool.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var result: Array[Dictionary] = []
	for i in mini(target_count, pool.size()):
		result.append(pool[i])
	return result


func _get_synergy_hint_for(upgrade_id: String) -> String:
	for syn_v in SYNERGIES:
		var syn: Dictionary = syn_v
		if active_synergies.has(String(syn["id"])):
			continue
		var reqs: Array = syn["requires"]
		if reqs.has(upgrade_id):
			for other in reqs:
				var o := String(other)
				if o != upgrade_id and get_stacks(o) > 0:
					return "★ ОТКРОЕТ СИНЕРГИЮ: %s!" % String(syn["code"])
	return ""


# Computed gameplay modifiers (combining Patches + Synergies + BIOS + Class)
func get_manual_fork_count() -> int:
	return 1 + get_stacks("raid_mirror")


func get_backup_cooldown() -> float:
	var cd := GameConstants.BASE_BACKUP_CD * pow(0.85, float(get_stacks("raid_mirror")))
	cd /= (1.0 + 0.12 * float(get_bios("bios_fork")))
	if active_class_id == "forkbomb_sh":
		cd *= 0.75
	elif active_class_id == "zip_42":
		cd *= 1.15
	return maxf(0.09, cd)


func get_compress_cooldown() -> float:
	var cd := GameConstants.BASE_COMPRESS_CD
	if active_class_id == "zip_42":
		cd *= 0.70
	return cd


func get_zip_keep_ratio() -> float:
	return maxf(0.18, float(GameConstants.ZIP_CONFIG["compression_keep"]) - 0.08 * float(get_stacks("gzip_ultra")))


func get_compress_radius() -> float:
	var r := GameConstants.BASE_COMPRESS_RADIUS * (1.0 + 0.30 * float(get_stacks("gzip_ultra")))
	if active_class_id == "zip_42":
		r *= 1.55
	return r


func get_zip_damage_mult() -> float:
	var m := 1.0 + 0.40 * float(get_stacks("gzip_ultra"))
	if active_class_id == "zip_42":
		m *= 1.25
	return m


func has_zip_bomb() -> bool:
	return has_synergy("zip_bomb_42") or active_class_id == "zip_42"


func get_hp_multiplier() -> float:
	var m := (1.0 + 0.22 * float(get_stacks("ecc_memory"))) * (1.0 + 0.14 * float(get_bios("bios_armor")))
	if active_class_id == "forkbomb_sh":
		m *= 0.80
	return m


func get_gen_hp_rescue() -> float:
	return minf(0.75, 0.30 * float(get_stacks("ecc_memory")))


func get_bitrot_mult() -> float:
	if active_class_id == "corrupt_0xdead":
		return 0.65
	return maxf(0.1, 1.0 - 0.45 * float(get_stacks("ecc_memory")))


func get_auto_fork_speed_mult() -> float:
	var m := (1.0 + 0.28 * float(get_stacks("fork_bomb"))) * (1.0 + 0.12 * float(get_bios("bios_fork")))
	if active_class_id == "forkbomb_sh":
		m *= 1.70
	return m


func get_max_auto_gen() -> int:
	var base := GameConstants.BASE_AUTO_MAX_GEN + get_stacks("fork_bomb")
	if active_class_id == "forkbomb_sh" or active_class_id == "corrupt_0xdead":
		base += 1
	return mini(GameConstants.MAX_GENERATION, base)


func get_restore_gen_cure() -> int:
	return get_stacks("snapshot_restore")


func get_restore_iframes() -> float:
	var base := 0.85 + 0.50 * float(get_stacks("snapshot_restore"))
	if has_synergy("raid5_immortal"):
		base = maxf(base, 3.0)
	return base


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


func is_swap_overdrive_active(disk_usage: float) -> bool:
	return has_synergy("swapfile_overdrive") and disk_usage >= 0.80


func get_quota_multiplier() -> float:
	return (1.0 + 0.35 * float(get_stacks("cloud_cache"))) * (1.0 + 0.15 * float(get_bios("bios_quota")))


func get_sync_multiplier() -> float:
	return 1.0 + 0.28 * float(get_stacks("cloud_cache"))


func get_payload_mult() -> float:
	return 1.0 + 0.45 * float(get_stacks("corrupt_payload"))


func get_purge_max_count() -> int:
	return 4 + 2 * get_stacks("corrupt_payload")


func get_magnet_radius() -> float:
	return 175.0 * (1.0 + 0.55 * float(get_bios("bios_magnet")))


func get_summary_tags() -> Array[String]:
	var tags: Array[String] = []
	for syn_v in SYNERGIES:
		var syn: Dictionary = syn_v
		if active_synergies.has(String(syn["id"])):
			tags.append("★" + String(syn["code"]))
	for item_v in CATALOG:
		var item: Dictionary = item_v
		var s := get_stacks(String(item["id"]))
		if s > 0:
			tags.append("%s x%d" % [String(item["code"]), s])
	return tags
