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

# Generation stats table (Gen 0..5)
# Each generation degrades in HP and stability, gets lighter on disk, faster, and more chaotic.
const GEN_CONFIG := [
	{
		"gen": 0,
		"tag": "orig.bak",
		"color": Color("#00f5ff"),
		"hp": 110.0,
		"mb": 10.0,
		"speed": 265.0,
		"radius": 17.0,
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
		"color": Color("#39ff14"),
		"hp": 82.0,
		"mb": 8.0,
		"speed": 292.0,
		"radius": 15.5,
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
		"color": Color("#ffe600"),
		"hp": 60.0,
		"mb": 6.2,
		"speed": 322.0,
		"radius": 14.0,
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
		"color": Color("#ff00aa"),
		"hp": 42.0,
		"mb": 4.6,
		"speed": 355.0,
		"radius": 12.8,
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
		"color": Color("#ff2a55"),
		"hp": 28.0,
		"mb": 3.2,
		"speed": 392.0,
		"radius": 11.5,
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
		"color": Color("#ffffff"),
		"hp": 18.0,
		"mb": 2.0,
		"speed": 430.0,
		"radius": 10.5,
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
	"color": Color("#d8ffff"),
	"base_hp": 175.0,
	"hp_per_merged": 28.0,
	"speed": 185.0,
	"radius": 24.0,
	"fire_cd": 0.52,
	"damage": 28.0,
	"compression_keep": 0.40, # Saves 60% disk space by default
}

const PARTITIONS := [
	{
		"name": "C:\\",
		"label": "PARTITION 0 // C:\\",
		"quota_mb": 64.0,
		"arena_half": Vector2(640.0, 430.0),
		"sync_target": 100.0,
	},
	{
		"name": "D:\\DATA",
		"label": "PARTITION 1 // D:\\DATA",
		"quota_mb": 160.0,
		"arena_half": Vector2(780.0, 520.0),
		"sync_target": 210.0,
	},
	{
		"name": "/dev/nvme0",
		"label": "PARTITION 2 // /dev/nvme0",
		"quota_mb": 340.0,
		"arena_half": Vector2(920.0, 610.0),
		"sync_target": 350.0,
	},
	{
		"name": "RAID_0://",
		"label": "PARTITION 3 // RAID_0://ARRAY",
		"quota_mb": 680.0,
		"arena_half": Vector2(1060.0, 700.0),
		"sync_target": 520.0,
	},
]


static func get_gen_data(gen: int) -> Dictionary:
	var idx := clampi(gen, 0, MAX_GENERATION)
	return GEN_CONFIG[idx]
