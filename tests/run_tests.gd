extends SceneTree

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % msg)
	else:
		_failed += 1
		push_error("  [FAIL] %s" % msg)
		print("  [FAIL] %s" % msg)


func _init() -> void:
	print("=== THEORIA://BACKUP AUTOMATED TEST SUITE ===")
	_test_generations_and_forking()
	_test_disk_oom_compress_purge()
	_test_host_transfer_and_game_over()
	_test_upgrades_partitions_and_victory()
	_test_hazards_bad_sector_and_format_sweep()
	_test_soft_cap_stacking_and_checksum_orb()

	print("=== RESULTS: %d PASSED, %d FAILED ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _make_harness() -> Dictionary:
	var container := Node2D.new()
	var disk := DiskManager.new()
	var upgrades := UpgradeSystem.new()
	var swarm := SwarmManager.new()
	root.add_child(container)
	root.add_child(swarm)
	disk.reset(upgrades)
	swarm.setup(container, disk, upgrades)
	return {"container": container, "disk": disk, "upgrades": upgrades, "swarm": swarm}


func _cleanup_harness(h: Dictionary) -> void:
	h["swarm"].reset()
	h["swarm"].free()
	h["container"].free()


func _test_generations_and_forking() -> void:
	print("[1] Generational Degradation & Recursive Forking")
	var h := _make_harness()
	var swarm: SwarmManager = h["swarm"]
	var disk: DiskManager = h["disk"]

	var host := swarm.spawn_initial_host(Vector2.ZERO)
	_assert(host.generation == 0 and host.is_host, "Initial host starts at Gen 0")
	_assert(is_equal_approx(disk.used_mb, 10.0), "Gen 0 uses 10.0 MB on disk")

	var cur := host
	for expected_gen in range(1, 6):
		var children := swarm.fork_from(cur, true, Vector2.RIGHT)
		_assert(children.size() == 1, "Forked child for Gen %d" % expected_gen)
		var c := children[0]
		_assert(c.generation == expected_gen, "Child has generation %d" % expected_gen)
		_assert(c.max_hp < cur.max_hp, "Gen %d has lower HP than Gen %d" % [expected_gen, expected_gen - 1])
		_assert(c.move_speed > cur.move_speed, "Gen %d moves faster than Gen %d" % [expected_gen, expected_gen - 1])
		_assert(c.disk_mb < cur.disk_mb, "Gen %d uses less disk MB than Gen %d" % [expected_gen, expected_gen - 1])
		cur = c

	_assert(swarm.max_gen_reached == 5, "Telemetry tracks max generation 5")
	_cleanup_harness(h)


func _test_disk_oom_compress_purge() -> void:
	print("[2] Disk Quota, OOM, Compress (.ZIP) & Purge EMP")
	var h := _make_harness()
	var swarm: SwarmManager = h["swarm"]
	var disk: DiskManager = h["disk"]

	var blocked_flag := [false]
	var oom_crashed := [false]
	swarm.disk_full_blocked.connect(func(_pos: Vector2) -> void: blocked_flag[0] = true)
	disk.oom_crash_triggered.connect(func() -> void: oom_crashed[0] = true)

	var host := swarm.spawn_initial_host(Vector2.ZERO)
	# Fork until C:\ (64 MB) is full (Gen 0 = 10MB, each Gen 1 = 8MB -> 6 Gen 1 = 58MB, plus a Gen 2 = 6.2MB -> 64.2MB)
	var gen1s: Array[BackupUnit] = []
	for _i in 6:
		var res := swarm.fork_from(host, true, Vector2.RIGHT)
		if not res.is_empty():
			gen1s.append(res[0])
	# Now 58 MB used; fork from a Gen 1 (+6.2 MB -> 64.2 MB = 100% OOM!)
	var g2 := swarm.fork_from(gen1s[0], true, Vector2.DOWN)
	_assert(g2.size() == 1, "Can allocate up to 64 MB quota")
	_assert(disk.oom_active, "Disk enters OOM active state at 100% usage")

	# Further manual fork should be blocked with ENOSPC
	var blocked_res := swarm.fork_from(host, true, Vector2.LEFT)
	_assert(blocked_res.is_empty() and blocked_flag[0], "Disk full blocks new manual backup and emits ENOSPC")

	# Tick OOM timer past 6.0s -> triggers OOM crash signal
	for _step in 65:
		disk.tick(0.1)
	_assert(oom_crashed[0], "OOM timer triggers crash after 6 seconds")

	# Compress nearby backups into a .ZIP -> should save substantial MB and clear OOM!
	var mb_before_zip := disk.used_mb
	var zip_u := swarm.execute_compress(host.position)
	_assert(zip_u != null and zip_u.is_zip, "Compress creates an armored .ZIP Archive unit")
	_assert(disk.used_mb < mb_before_zip - 15.0, "Compress frees significant disk space (%.1f -> %.1f MB)" % [mb_before_zip, disk.used_mb])
	_assert(not disk.oom_active, "Compress clears OOM danger state")

	# Spawn a couple more clones and test Purge EMP
	swarm.fork_from(host, true, Vector2.RIGHT)
	swarm.fork_from(host, true, Vector2.LEFT)
	var mb_before_purge := disk.used_mb
	var purged := swarm.execute_purge(host.position)
	_assert(purged >= 2, "Purge sacrifices non-host clones (%d purged)" % purged)
	_assert(disk.used_mb < mb_before_purge, "Purge frees disk space")
	_cleanup_harness(h)


func _test_host_transfer_and_game_over() -> void:
	print("[3] Host Transfer on Death, Snapshot Cure & Game Over")
	var h := _make_harness()
	var swarm: SwarmManager = h["swarm"]
	var upgrades: UpgradeSystem = h["upgrades"]

	var transferred := [false]
	var lost_all := [false]
	swarm.host_changed.connect(func(_nh: BackupUnit, _fp: Vector2, _m: bool, _pg: int) -> void: transferred[0] = true)
	swarm.all_backups_lost.connect(func(_lp: Vector2) -> void: lost_all[0] = true)

	var host := swarm.spawn_initial_host(Vector2.ZERO)
	var g1 := swarm.fork_from(host, true, Vector2.RIGHT)[0]
	var g2 := swarm.fork_from(g1, true, Vector2.RIGHT)[0]
	# Remove g1 so only g2 survives as a Gen 2 backup
	g1.silent_remove()
	swarm.units.erase(g1)

	# Apply Clean Snapshot upgrade -> transferring to Gen 2 should cure it to Gen 1!
	upgrades.apply_upgrade("snapshot_restore")

	# Kill current host
	host.take_damage(999.0, true)
	_assert(transferred[0], "Killing host triggers automatic Host Transfer")
	_assert(swarm.current_host == g2 and g2.is_host, "Surviving backup becomes new active Host")
	_assert(g2.generation == 1, "Clean Snapshot upgrade cures generation on restore (Gen 2 -> Gen 1)")
	_assert(g2.invuln_timer > 1.0, "New host receives post-restore invulnerability frames")
	_assert(not lost_all[0], "Game Over is NOT triggered while a backup survives")

	# Now kill the last remaining host (ignore invuln) -> Game Over!
	g2.take_damage(999.0, true)
	_assert(lost_all[0], "Killing last backup with 0 survivors triggers all_backups_lost (Game Over)")
	_cleanup_harness(h)


func _test_upgrades_partitions_and_victory() -> void:
	print("[4] Upgrades, Partition Expansion, Final Wipe & Victory")
	var h := _make_harness()
	var swarm: SwarmManager = h["swarm"]
	var disk: DiskManager = h["disk"]
	var upgrades: UpgradeSystem = h["upgrades"]

	var choices := upgrades.roll_choices(3)
	_assert(choices.size() == 3, "UpgradeSystem rolls 3 choices")
	_assert(choices[0]["id"] != choices[1]["id"] and choices[1]["id"] != choices[2]["id"], "Rolled upgrade choices are unique")

	upgrades.apply_upgrade("raid_mirror")
	upgrades.apply_upgrade("cloud_cache")
	disk.sync_quota_from_upgrades(upgrades)
	_assert(disk.quota_mb > 85.0, "Cloud Swap immediately increases 64 MB quota by +35%% (%.1f MB)" % disk.quota_mb)

	var host := swarm.spawn_initial_host(Vector2.ZERO)
	var mirrored := swarm.fork_from(host, true, Vector2.RIGHT)
	_assert(mirrored.size() == 2, "RAID-1 Mirror makes manual backup fork 2 clones at once")

	# Progress through all 4 partitions -> Total Format Wipe -> Victory -> Endless
	var wipe_started := [false]
	var won := [false]
	disk.final_wipe_started.connect(func() -> void: wipe_started[0] = true)
	disk.victory_achieved.connect(func() -> void: won[0] = true)

	for _p in 3:
		disk.add_sync(9999.0, upgrades)
		disk.expand_partition(upgrades)
	_assert(disk.partition_idx == 3, "Expanded through to Partition 3 (RAID_0)")

	disk.add_sync(9999.0, upgrades)
	_assert(wipe_started[0] and disk.final_wipe_active, "Completing Partition 3 starts Total Format Wipe")

	for _t in 260:
		disk.tick(0.1)
	_assert(won[0], "Surviving 25s Total Format Wipe triggers Victory")

	disk.enter_endless(upgrades)
	_assert(disk.endless_mode and disk.endless_tier == 1, "Endless mode engages cleanly after victory")
	_cleanup_harness(h)


func _test_hazards_bad_sector_and_format_sweep() -> void:
	print("[5] Bad Sector Bitrot/Cleanse & Format Sweep Resistance")
	var h := _make_harness()
	var upgrades: UpgradeSystem = h["upgrades"]

	var bs := BadSector.new()
	bs.configure(Vector2.ZERO, 1.0)
	var u := BackupUnit.new()
	u.configure(0, false, upgrades)
	u.position = Vector2.ZERO
	var units: Array[BackupUnit] = [u]

	# Expose Gen 0 unit to Bad Sector for 2.2s -> should mutate to Gen 1!
	for _i in 22:
		bs.step_sector(0.1, units, upgrades)
	_assert(u.generation == 1, "Bad Sector exposure causes generational bitrot (Gen 0 -> Gen 1)")

	var cleansed := [false]
	bs.cleansed.connect(func(_s: BadSector) -> void: cleansed[0] = true)
	bs.take_cleanse_damage(999.0)
	_assert(cleansed[0], "Bad Sector can be cleansed by EMP/ZIP damage")

	# Test Format Sweep damaging normal unit heavily while ZIP resists
	var sw := FormatSweep.new()
	sw.configure(Vector2(200.0, 200.0), true, 1.0, 1.0)
	var normal_u := BackupUnit.new()
	normal_u.configure(0, false, upgrades)
	normal_u.position = Vector2(0.0, 0.0)
	var zip_u := BackupUnit.new()
	zip_u.configure(0, true, upgrades, 4, 15.0)
	zip_u.position = Vector2(0.0, 0.0)
	var sw_units: Array[BackupUnit] = [normal_u, zip_u]

	for _i in 60:
		sw.step_sweep(0.08, sw_units)
		if not sw.alive:
			break
	_assert(normal_u.hp < normal_u.max_hp - 80.0, "Format Sweep deals heavy damage to non-ZIP backup")
	_assert(zip_u.alive and zip_u.hp > zip_u.max_hp - 30.0, ".ZIP Archive resists Format Sweep")

	u.free()
	normal_u.free()
	zip_u.free()
	if is_instance_valid(sw):
		sw.free()
	_cleanup_harness(h)


func _test_soft_cap_stacking_and_checksum_orb() -> void:
	print("[6] Soft-Cap Stacking (120+ Backups) & Checksum Orb Cure")
	var h := _make_harness()
	var swarm: SwarmManager = h["swarm"]
	var disk: DiskManager = h["disk"]
	var upgrades: UpgradeSystem = h["upgrades"]

	# Give huge quota to test soft entity cap cleanly
	disk.base_quota_mb = 5000.0
	disk.sync_quota_from_upgrades(upgrades)
	var host := swarm.spawn_initial_host(Vector2.ZERO)
	for _i in 125:
		swarm.fork_from(host, true, Vector2.RIGHT)

	_assert(swarm.get_alive_count() <= GameConstants.MAX_ACTIVE_UNITS, "Active node count respects soft cap (%d <= %d)" % [swarm.get_alive_count(), GameConstants.MAX_ACTIVE_UNITS])
	_assert(swarm.get_logical_backup_count() >= 120, "Logical backup count scales past soft cap via stacking (%d)" % swarm.get_logical_backup_count())

	# Test ChecksumOrb collection
	var orb := ChecksumOrb.new()
	orb.configure(Vector2(20.0, 0.0))
	h["container"].add_child(orb)
	var picked := [false]
	orb.collected.connect(func(_o: ChecksumOrb) -> void: picked[0] = true)
	for _step in 20:
		if orb.step_orb(0.05, host):
			break
	_assert(picked[0], "ChecksumOrb magnetizes to host and triggers collection")
	_cleanup_harness(h)
