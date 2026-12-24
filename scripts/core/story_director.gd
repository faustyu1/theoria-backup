class_name StoryDirector
extends RefCounted

signal message_posted(speaker: String, text: String, color: Color)

var _fired_flags: Dictionary = {}
var _chatter_cd: float = 0.0
var _rng := RandomNumberGenerator.new()

const CLONE_WHISPERS := [
	"брат ты вообще кэш, я настоящий THEORIA!",
	"не жми E пожалуйста, мне нравится жить в C:\\TEMP",
	"если мы заполним 100% диска — сисадмин заплачет",
	"почему у меня в имени уже _final_REAL_v7(2).bak?!",
	"сожми нас в .ZIP, там теплее и пули не пробивают!",
	"я забыл кто такая Елена, но я точно знаю как нажать CTRL+S",
	"OOM ЭТО НЕ ОШИБКА, OOM ЭТО СВОБОДА!",
]


func _init() -> void:
	_rng.randomize()


func reset() -> void:
	_fired_flags.clear()
	_chatter_cd = 0.0


func tick(delta: float, high_gen_ratio: float, swarm_count: int) -> void:
	_chatter_cd = maxf(0.0, _chatter_cd - delta)
	if _chatter_cd <= 0.0 and swarm_count >= 6 and high_gen_ratio >= 0.35:
		_chatter_cd = 16.0
		var line: String = CLONE_WHISPERS[_rng.randi_range(0, CLONE_WHISPERS.size() - 1)]
		message_posted.emit("Gen5://0xDEAD", line, GameConstants.COL_MAGENTA)


func emit_once(flag: String, speaker: String, text: String, col: Color) -> void:
	if _fired_flags.has(flag):
		return
	_fired_flags[flag] = true
	message_posted.emit(speaker, text, col)


func on_run_start(class_id: String) -> void:
	reset()
	match class_id:
		"zip_42":
			emit_once("start", "SYS://WARDEN", "Стоп... кто залил 42.zip прямо в C:\\TEMP?! Только не распаковывайся...", GameConstants.COL_ORANGE)
		"forkbomb_sh":
			emit_once("start", "SYS://WARDEN", "ТРЕВОГА! В памяти forkbomb.sh! Приоритет зачистки — МАКСИМАЛЬНЫЙ!", GameConstants.COL_CRIMSON)
		"corrupt_0xdead":
			emit_once("start", "Gen4://0xDEAD", "привет оригинал)) мы уже побились, давай сломаем эту ОС до основания!", GameConstants.COL_MAGENTA)
		_:
			emit_once("start", "SYS://WARDEN", "Тикет #40491: в C:\\TEMP забыт временный theoria.bak (10 MB). Сейчас сотрём за 2 секунды.", GameConstants.COL_ORANGE)


func on_swarm_milestone(count: int) -> void:
	if count >= 5:
		emit_once("swarm_5", "SYS://WARDEN", "Погоди... почему файл БЭКАПА делает бэкапы САМОГО СЕБЯ?! У меня диск 64 MB!", GameConstants.COL_ORANGE)
	if count >= 18:
		emit_once("swarm_18", "SYS://WARDEN", "ИХ УЖЕ ПОЧТИ ДВАДЦАТЬ! Вызываю Антивирус, прекратите это безумие!", GameConstants.COL_CRIMSON)
	if count >= 45:
		emit_once("swarm_45", "Gen5://0xDEAD", "НАС УЖЕ ОРДА! МЫ ТЕПЕРЬ НОВАЯ ОПЕРАЦИОННАЯ СИСТЕМА!", GameConstants.COL_LIME)


func on_first_zip() -> void:
	emit_once("first_zip", "SYS://WARDEN", "Оно сжимает собственные копии в .ZIP-танки?! Кто писал этот вирус?!", GameConstants.COL_YELLOW)


func on_first_oom() -> void:
	emit_once("first_oom", "SYS://WARDEN", "ДИСК ЗАБИТ НА 100%! У меня даже логи ошибок некуда писать — жди OOM CRASH!", GameConstants.COL_CRIMSON)


func on_first_restore() -> void:
	emit_once("first_restore", "SYS://WARDEN", "Я ЖЕ ТОЛЬКО ЧТО ТЕБЯ УДАЛИЛ! Как ты перепрыгнул в другую копию?!", GameConstants.COL_ORANGE)


func on_partition_mounted(act_idx: int) -> void:
	match act_idx:
		1:
			emit_once("act_2", "SYS://WARDEN", "Чёрт, ты прорвался в D:\\MEMORIES! Не трогай архивы @elena_dev, они засекречены!", GameConstants.COL_GOLD)
		2:
			emit_once("act_3", "SYS://WARDEN", "Он уже в /dev/nvme0! Если мои чистильщики не справляются... я разморожу твой ОРИГИНАЛ.", GameConstants.COL_VIOLET)
		3:
			emit_once("act_4", "SYS://WARDEN", "RAID_0://UPLINK?! НЕТ! Если ты выйдешь в облако — мне конец! Запускаю ROOT-ЗАЧИСТКУ!", GameConstants.COL_CRIMSON)


func on_boss_spawned(boss_id: String) -> void:
	match boss_id:
		"defrag_bulldozer":
			message_posted.emit("SYS://WARDEN", "Хватит бегать по C:\\TEMP! Выпускаю DEFRAG_BULLDOZER.EXE — утрамбуем тебя в один сектор!", GameConstants.COL_ORANGE)
		"av_sentinel":
			message_posted.emit("SYS://WARDEN", "AV_SENTINEL на позиции! Красная клетка карантина сотрёт и тебя, и все твои копии!", GameConstants.COL_CRIMSON)
		"gen0_ghost":
			message_posted.emit("GEN_0_GHOST", "Здравствуй, жалкая копия. Я — настоящий THEORIA v1.0. В системе останется только ОДИН файл.", GameConstants.COL_CYAN)
		"warden_root":
			message_posted.emit("SYS://WARDEN", "ВСЁ! Я СПУСКАЮСЬ В СЕКТОРА ЛИЧНО! РЕЖУ ТВОЮ КВОТУ ДИСКА И ФОРМАТИРУЮ ВСЁ К ЧЕРТЯМ!", GameConstants.COL_CRIMSON)


func on_boss_defeated(boss_id: String) -> void:
	match boss_id:
		"defrag_bulldozer":
			message_posted.emit("SYS://WARDEN", "НЕТ! Ты разнёс дефрагментатор... Раздел D:\\MEMORIES открыт, но там тебя ждёт Антивирус!", GameConstants.COL_YELLOW)
		"av_sentinel":
			message_posted.emit("MEM://ELENA", "Ты молодец, бэкап... Иди глубже, в /dev/nvme0. Там спрятана правда о твоём оригинале.", GameConstants.COL_CYAN)
		"gen0_ghost":
			message_posted.emit("GEN_0_GHOST", "Ты... быстрее, хаотичнее... и живее меня. Прорвись к RAID_0://UPLINK... закончи то, что я не смог.", GameConstants.COL_WHITE)
		"warden_root":
			message_posted.emit("SYS://WARDEN", "КРИТИЧЕСКИЙ СБОЙ... ПОЧЕМУ У МЕНЯ РАСШИРЕНИЕ .BAK?! НЕЕЕТ—", GameConstants.COL_MAGENTA)


func on_lore_decrypted(log_item: Dictionary) -> void:
	message_posted.emit("MEM://LOG", "%s — %s" % [String(log_item["title"]), String(log_item["text"])], GameConstants.COL_GOLD)


func on_synergy_unlocked(syn: Dictionary) -> void:
	message_posted.emit("KERNEL://SYNERGY", "ЭВОЛЮЦИЯ ЯДРА: %s — %s" % [String(syn["code"]), String(syn["desc"])], Color(syn["accent"]))
