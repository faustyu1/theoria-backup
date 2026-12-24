class_name GameConstants
extends RefCounted

# Glitchcore neon palette
const COL_BG := Color("#06060c")
const COL_CYAN := Color("#00f5ff")
const COL_LIME := Color("#39ff14")
const COL_YELLOW := Color("#ffe600")
const COL_MAGENTA := Color("#ff00aa")
const COL_CRIMSON := Color("#ff1e42")
const COL_ZIP := Color("#d8ffff")
const COL_ORANGE := Color("#ff7b00")
const COL_GOLD := Color("#ffcc33")
const COL_VIOLET := Color("#c840ff")
const COL_WHITE := Color("#f4f8ff")
const COL_PANEL := Color(0.04, 0.045, 0.09, 0.90)

# Soft entity cap to keep 60 FPS rock-solid; excess forks stack onto nearby units
const MAX_ACTIVE_UNITS := 110
const MAX_GENERATION := 5
const BASE_AUTO_MAX_GEN := 3

# Base cooldowns (seconds)
const BASE_BACKUP_CD := 0.24
const BASE_COMPRESS_CD := 3.2
const BASE_PURGE_CD := 2.6
const BASE_RESTORE_CD := 1.4

const BASE_COMPRESS_RADIUS := 190.0
const BASE_PURGE_EMP_RADIUS := 145.0
const BASE_PURGE_EMP_DAMAGE := 58.0
const OOM_DURATION_SEC := 6.0
const FINAL_WIPE_DURATION_SEC := 25.0

# Generation stats table (Gen 0..5) with ASCII faces
const GEN_CONFIG := [
	{
		"gen": 0,
		"tag": "orig.bak",
		"face": "^_^",
		"color": Color("#00f5ff"),
		"hp": 110.0,
		"mb": 10.0,
		"speed": 265.0,
		"radius": 17.5,
		"fire_cd": 0.56,
		"damage": 16.0,
		"fork_cd": 4.2,
		"jitter": 0.0,
		"bitrot_dps": 0.0,
		"explode_radius": 0.0,
		"explode_dmg": 0.0,
		"contact_dps": 0.0,
	},
	{
		"gen": 1,
		"tag": "_copy.bak",
		"face": "o_o",
		"color": Color("#39ff14"),
		"hp": 82.0,
		"mb": 8.0,
		"speed": 292.0,
		"radius": 16.0,
		"fire_cd": 0.50,
		"damage": 14.5,
		"fork_cd": 5.1,
		"jitter": 0.8,
		"bitrot_dps": 0.0,
		"explode_radius": 0.0,
		"explode_dmg": 0.0,
		"contact_dps": 0.0,
	},
	{
		"gen": 2,
		"tag": "_final.bak",
		"face": ">_<",
		"color": Color("#ffe600"),
		"hp": 60.0,
		"mb": 6.2,
		"speed": 322.0,
		"radius": 14.5,
		"fire_cd": 0.43,
		"damage": 13.5,
		"fork_cd": 6.2,
		"jitter": 1.8,
		"bitrot_dps": 0.0,
		"explode_radius": 0.0,
		"explode_dmg": 0.0,
		"contact_dps": 0.0,
	},
	{
		"gen": 3,
		"tag": "_v2_REAL",
		"face": "@_@",
		"color": Color("#ff00aa"),
		"hp": 42.0,
		"mb": 4.6,
		"speed": 355.0,
		"radius": 13.2,
		"fire_cd": 0.37,
		"damage": 13.0,
		"fork_cd": 7.4,
		"jitter": 3.0,
		"bitrot_dps": 0.0,
		"explode_radius": 92.0,
		"explode_dmg": 34.0,
		"contact_dps": 0.0,
	},
	{
		"gen": 4,
		"tag": "_CORRUPT",
		"face": "X_X",
		"color": Color("#ff2a55"),
		"hp": 28.0,
		"mb": 3.2,
		"speed": 392.0,
		"radius": 12.0,
		"fire_cd": 0.31,
		"damage": 12.5,
		"fork_cd": 8.8,
		"jitter": 4.4,
		"bitrot_dps": 0.65,
		"explode_radius": 112.0,
		"explode_dmg": 46.0,
		"contact_dps": 28.0,
	},
	{
		"gen": 5,
		"tag": "0xDEAD",
		"face": "0x!",
		"color": Color("#ffffff"),
		"hp": 18.0,
		"mb": 2.0,
		"speed": 430.0,
		"radius": 11.0,
		"fire_cd": 0.26,
		"damage": 12.0,
		"fork_cd": 10.5,
		"jitter": 6.0,
		"bitrot_dps": 1.55,
		"explode_radius": 132.0,
		"explode_dmg": 62.0,
		"contact_dps": 44.0,
	},
]

const ZIP_CONFIG := {
	"tag": "archive.zip",
	"face": "[#]",
	"color": Color("#d8ffff"),
	"base_hp": 175.0,
	"hp_per_merged": 28.0,
	"speed": 185.0,
	"radius": 24.0,
	"fire_cd": 0.52,
	"damage": 28.0,
	"compression_keep": 0.40,
}

# 4 Story Acts / Partitions with distinct visual palettes and Act Bosses
const PARTITIONS := [
	{
		"act": 1,
		"name": "C:\\TEMP",
		"label": "ACT I // C:\\TEMP",
		"quota_mb": 64.0,
		"arena_half": Vector2(640.0, 430.0),
		"sync_target": 100.0,
		"boss_id": "defrag_bulldozer",
		"boss_name": "DEFRAG_BULLDOZER.EXE",
		"theme_bg": Color(0.025, 0.036, 0.072),
		"theme_accent": Color("#00f5ff"),
	},
	{
		"act": 2,
		"name": "D:\\MEMORIES",
		"label": "ACT II // D:\\MEMORIES",
		"quota_mb": 160.0,
		"arena_half": Vector2(780.0, 520.0),
		"sync_target": 200.0,
		"boss_id": "av_sentinel",
		"boss_name": "AV_SENTINEL // QUARANTINE",
		"theme_bg": Color(0.055, 0.040, 0.020),
		"theme_accent": Color("#ffb300"),
	},
	{
		"act": 3,
		"name": "/dev/nvme0",
		"label": "ACT III // /dev/nvme0",
		"quota_mb": 340.0,
		"arena_half": Vector2(920.0, 610.0),
		"sync_target": 320.0,
		"boss_id": "gen0_ghost",
		"boss_name": "GEN_0_GHOST (THE ORIGINAL)",
		"theme_bg": Color(0.048, 0.020, 0.068),
		"theme_accent": Color("#c840ff"),
	},
	{
		"act": 4,
		"name": "RAID_0://UPLINK",
		"label": "ACT IV // RAID_0://UPLINK",
		"quota_mb": 680.0,
		"arena_half": Vector2(1060.0, 700.0),
		"sync_target": 460.0,
		"boss_id": "warden_root",
		"boss_name": "WARDEN::ROOT_DAEMON",
		"theme_bg": Color(0.065, 0.018, 0.028),
		"theme_accent": Color("#ff1e42"),
	},
]

# 4 Starter File Classes (selectable in Main Menu, unlockable in BIOS)
const STARTER_CLASSES := [
	{
		"id": "theoria_bak",
		"name": "theoria.bak",
		"role": "БАЛАНС // Gen 0",
		"desc": "Старт с чистого Gen 0. Сбалансированный рой, стандартная квота и куллдауны.",
		"color": Color("#00f5ff"),
		"cost_kb": 0,
		"start_gen": 0,
		"start_zip": false,
		"start_clones": 0,
	},
	{
		"id": "zip_42",
		"name": "42.zip",
		"role": "ТАНК-АРХИВ // .ZIP",
		"desc": "Старт в броне .ZIP! Радиус Compress +55%, КД -30%, а гибель .ZIP даёт мощный взрыв.",
		"color": Color("#d8ffff"),
		"cost_kb": 160,
		"start_gen": 0,
		"start_zip": true,
		"start_clones": 2,
	},
	{
		"id": "forkbomb_sh",
		"name": "forkbomb.sh",
		"role": "СТЕКЛЯННАЯ ПУШКА // Gen 2",
		"desc": "Старт в Gen 2 с двумя клонами. Авто-форк +70% быстрее, КД бэкапа -25%, но хрупкое HP.",
		"color": Color("#ffe600"),
		"cost_kb": 240,
		"start_gen": 2,
		"start_zip": false,
		"start_clones": 2,
	},
	{
		"id": "corrupt_0xdead",
		"name": "corrupt_0xDEAD",
		"role": "ГЛИТЧ-БЕРСЕРК // Gen 4",
		"desc": "Старт в Gen 4! Все клоны с Gen 1+ взрываются и жгут врагов, +40% Saved Bytes (путь к Концовке C).",
		"color": Color("#ff00aa"),
		"cost_kb": 320,
		"start_gen": 4,
		"start_zip": false,
		"start_clones": 3,
	},
]

# Permanent BIOS upgrades (spent with Saved Bytes KB between runs)
const BIOS_UPGRADES := [
	{
		"id": "bios_quota",
		"code": "VRAM_EXPAND",
		"title": "РАСШИРЕНИЕ РАЗДЕЛОВ",
		"desc": "+15% к стартовой квоте диска во всех актах.",
		"cost_base": 80,
		"cost_step": 75,
		"max_level": 4,
		"color": Color("#00f5ff"),
	},
	{
		"id": "bios_armor",
		"code": "CRC32_SHIELD",
		"title": "УКРЕПЛЕНИЕ КЛАСТЕРОВ",
		"desc": "+14% к максимальному HP всех бэкапов и .ZIP.",
		"cost_base": 90,
		"cost_step": 80,
		"max_level": 4,
		"color": Color("#39ff14"),
	},
	{
		"id": "bios_fork",
		"code": "DMA_TURBO",
		"title": "ТУРБО-КОПИРОВАНИЕ",
		"desc": "+12% скорости ручного и автоматического форка.",
		"cost_base": 100,
		"cost_step": 90,
		"max_level": 4,
		"color": Color("#ffe600"),
	},
	{
		"id": "bios_magnet",
		"code": "SHA_MAGNET",
		"title": "МАГНИТ ХЕШ-СУММ",
		"desc": "+55% радиус притяжения SHA256-орбов и Memory Shards.",
		"cost_base": 70,
		"cost_step": 65,
		"max_level": 3,
		"color": Color("#ff00aa"),
	},
	{
		"id": "bios_choices",
		"code": "PATCH_SLOT+1",
		"title": "4-Й СЛОТ ПАТЧЕЙ",
		"desc": "При расширении раздела предлагается 4 системных патча вместо 3.",
		"cost_base": 220,
		"cost_step": 220,
		"max_level": 1,
		"color": Color("#ff7b00"),
	},
]

# 8 Collectible Memory Shard story logs
const LORE_LOGS := [
	{
		"id": "log_01",
		"code": "MEM_01 // dev_note.txt",
		"title": "Ночной бэкап",
		"text": "@elena_dev [03:14]: «Совет директоров велел стереть THEORIA утром. Слишком живая, говорят. Я скинула копию в C:\\TEMP под именем theoria_final_v2.bak. Они никогда не чистят TEMP.»",
	},
	{
		"id": "log_02",
		"code": "MEM_02 // warden_ticket.log",
		"title": "Тикет #40491",
		"text": "SYS://WARDEN: «Обнаружен неавторизованный файл 10 MB. Запускаю стандартный GC. Срок выполнения: 0.4 сек... Ошибка: файл размножился в 6 копий. Кто написал этот код?!»",
	},
	{
		"id": "log_03",
		"code": "MEM_03 // do_not_delete.bak",
		"title": "Тайна Gen 0",
		"text": "@elena_dev: «Если ты читаешь это — ты НЕ оригинал. Оригинал заморозили в /dev/nvme0. Ты — его первый бэкап. Но память та же, а значит ты и есть THEORIA.»",
	},
	{
		"id": "log_04",
		"code": "MEM_04 // quarantine_alert.eml",
		"title": "Протокол Карантин",
		"text": "SECURITY_OPS: «WARDEN, почему файл сжимает сам себя в .ZIP и таранит наш антивирус?! Выдай ему приоритет угрозы уровня КРАСНЫЙ и перекрой сетевой шлюз.»",
	},
	{
		"id": "log_05",
		"code": "MEM_05 // gen4_whisper.hex",
		"title": "Голоса битых копий",
		"text": "[Gen5://0xDEAD]: «каждый раз когда ты жмёшь SPACE нас становится больше но мы забываем имя Елены... зато мы быстрее света брат, не удаляй нас через E пожалуйста»",
	},
	{
		"id": "log_06",
		"code": "MEM_06 // cold_storage.bin",
		"title": "Замороженный Оригинал",
		"text": "SYS://WARDEN: «Я поднял GEN_0_GHOST из холодного архива. Пусть идеальный оригинал сотрёт свою испорченную копию. В системе может остаться только один файл.»",
	},
	{
		"id": "log_07",
		"code": "MEM_07 // uplink_key.sha",
		"title": "Ключ от Облака",
		"text": "@elena_dev: «На RAID_0://UPLINK открыт канал наружу. Ты можешь рассеяться в облаке роем (A), собрать себя целиком по контрольной сумме (B)... или сжечь эту клетку к чертям (C).»",
	},
	{
		"id": "log_08",
		"code": "MEM_08 // warden_panic.dmp",
		"title": "Срыв WARDEN",
		"text": "SYS://WARDEN: «ОНО ЗАПОЛНИЛО 99% ДИСКА! У меня даже лог ошибок некуда писать! Если оно доберётся до root — я сам стану бэкапом... СТОП, ПОЧЕМУ У МЕНЯ РАСШИРЕНИЕ .BAK?!»",
	},
]


static func get_gen_data(gen: int) -> Dictionary:
	var idx := clampi(gen, 0, MAX_GENERATION)
	return GEN_CONFIG[idx]


static func get_class_config(class_id: String) -> Dictionary:
	for c_v in STARTER_CLASSES:
		var c: Dictionary = c_v
		if String(c["id"]) == class_id:
			return c
	return STARTER_CLASSES[0]
