extends TestSuite
## Every stage in data/worlds.json builds the same way every time and can be finished at rank 1.

const Run := preload("res://scripts/run/run.gd")


func _stages() -> Array:
	var out := []
	for w in GameData.world_list():
		for s in w["stages"]:
			out.append(s)
	return out


func _things() -> Dictionary:
	return GameData.worlds["things"]


func test_same_seed_same_stage() -> void:
	for s in _stages():
		var a := StageGenerator.generate(s, _things(), GameData.worlds["speed"])
		var b := StageGenerator.generate(s, _things(), GameData.worlds["speed"])
		check_eq(JSON.stringify(a), JSON.stringify(b), "%s is the same twice" % s["id"])


func test_exact_gas_items_and_things_inside_the_stage() -> void:
	for s in _stages():
		var l := StageGenerator.generate(s, _things(), GameData.worlds["speed"])
		check_eq(l["gas"].size(), int(s["gas_items"]), "%s gas items" % s["id"])
		var wanted := 0
		for k in s["things"]:
			wanted += int(s["things"][k])
		check(l["things"].size() >= wanted * 0.7, "%s keeps most of its %d things (got %d)" % [s["id"], wanted, l["things"].size()])
		check_eq(l["tigers"].size(), int(s.get("tigers", 0)), "%s tigers" % s["id"])
		check_eq(l["mosquitoes"].size(), int(s.get("mosquitoes", 0)), "%s mosquitoes" % s["id"])
		for t in l["things"]:
			check(t["x"] > StageGenerator.START_CLEAR and t["x"] < l["length"] - StageGenerator.END_CLEAR * 0.5, "%s %s at %d is inside the stage" % [s["id"], t["type"], t["x"]])
			check(_things().has(t["type"]), "%s knows %s" % [s["id"], t["type"]])
		for g in l["gas"]:
			check(g["x"] > 0 and g["x"] < l["length"], "%s gas at %d is inside the stage" % [s["id"], g["x"]])


func test_floor_is_whole_and_things_stay_dry() -> void:
	for s in _stages():
		var l := StageGenerator.generate(s, _things(), GameData.worlds["speed"])
		var x := -1000.0
		while x < l["length"] + 600:
			var covered := false
			for g in l["ground"]:
				covered = covered or (x >= g["x0"] and x < g["x1"])
			check(covered, "%s has floor at %d" % [s["id"], x])
			x += 50
		for t in l["things"]:
			if int(t["tier"]) == 0:
				check(not StageGenerator.floor_at(l, t["x"])["water"], "%s %s at %d isn't in water" % [s["id"], t["type"], t["x"]])
				check(not StageGenerator.floor_at(l, t["x"])["pit"], "%s %s at %d isn't over a pit" % [s["id"], t["type"], t["x"]])


func test_platform_things_stand_on_platforms() -> void:
	for s in _stages():
		var l := StageGenerator.generate(s, _things(), GameData.worlds["speed"])
		for t in l["things"]:
			if int(t["tier"]) > 0:
				check(StageGenerator._platform_over(l, t["x"], int(t["tier"])), "%s %s at %d has a platform under it" % [s["id"], t["type"], t["x"]])


## Anything a rank-1 headbutt can't break must be low and narrow enough for a double jump,
## with the stage's gravity, at the starting speed.
func test_everything_can_be_passed_at_rank_1() -> void:
	var base_speed := float(GameData.worlds["speed"]["base_px_s"])
	for s in _stages():
		var g: float = Run.GRAVITY * float(s.get("gravity", 1.0))
		var v0 := sqrt(2.0 * Run.GRAVITY * Run.JUMP_HEIGHT)
		var single_h := v0 * v0 / (2.0 * g)
		var single_t := 2.0 * v0 / g
		for type in s["things"]:
			var d: Dictionary = _things()[type]
			if d.has("air"):
				check(float(d["air"]) > Run.BODY_H + 20, "%s: room to run under a %s" % [s["id"], type])
				continue
			if Progression.headbutt_breaks({"headbutt": 1}, int(d.get("hp", 0))):
				continue
			check(float(d["h"]) < single_h * 1.85, "%s: a double jump clears a %s (h %d, reach %d)" % [s["id"], type, d["h"], single_h * 1.85])
			check(float(d["w"]) + Run.HALF_W * 2 < base_speed * single_t * 1.6, "%s: a double jump is long enough for a %s" % [s["id"], type])


## Pits (#8): every stage with a pit_chance has some, and each one is fair: a rank-1 single jump at the
## speed there clears it, with a clear run-up, room to come back after, and no water, tiger or platform
## end that would push the donkey in.
func test_pits_are_fair() -> void:
	var speed: Dictionary = GameData.worlds["speed"]
	for s in _stages():
		var l := StageGenerator.generate(s, _things(), speed)
		var pits: Array = l["ground"].filter(func(g): return g["pit"])
		if float(s.get("pit_chance", 0.0)) > 0.0:
			check(pits.size() > 0, "%s has pits" % s["id"])
		var last_x1 := -INF
		for g in pits:
			var x0: float = g["x0"]
			var x1: float = g["x1"]
			var gap := x1 - x0 - StageGenerator.FOOT * 2
			var jump := StageGenerator.pit_width(s, speed, x0)
			check(gap <= jump * StageGenerator.PIT_SHARE[1] + 0.5, "%s pit at %d (%d px) fits a rank-1 jump (%d px)" % [s["id"], x0, gap, jump])
			check(x0 > StageGenerator.START_CLEAR and x1 < l["length"] - StageGenerator.END_CLEAR, "%s pit at %d is inside the stage" % [s["id"], x0])
			check(x0 - last_x1 > 800, "%s pits at %d are apart" % [s["id"], x0])
			last_x1 = x1
			check(not StageGenerator._in_water(l, (x0 + x1) / 2, (x1 - x0) / 2 + 300), "%s pit at %d is away from water" % [s["id"], x0])
			for t in l["things"]:
				if int(t["tier"]) == 0:
					check(t["x"] < x0 - StageGenerator.PIT_BEFORE + 60 or t["x"] > x1 + StageGenerator.PIT_AFTER - 60, "%s %s at %d leaves the pit at %d clear" % [s["id"], t["type"], t["x"], x0])
			for t in l["tigers"]:
				check(x1 < t - 600 or x0 > t + 1700, "%s pit at %d is away from the tiger at %d" % [s["id"], x0, t])
			for pl in l["platforms"]:
				check(pl["x1"] < x0 - 450 or pl["x1"] > x1, "%s: running off the platform ending at %d doesn't drop into the pit at %d" % [s["id"], pl["x1"], x0])


## The donkey keeps its footing while one foot is still on the floor, and has none over the middle of a pit.
func test_footing_at_a_pit_edge() -> void:
	var l := {"ground": [
		{"x0": 0.0, "x1": 1000.0, "water": false, "pit": false},
		{"x0": 1000.0, "x1": 1200.0, "water": false, "pit": true},
		{"x0": 1200.0, "x1": 3000.0, "water": false, "pit": false}]}
	check(not StageGenerator.footing(l, 1000.0 + StageGenerator.FOOT - 1)["pit"], "one foot on the near edge")
	check(StageGenerator.footing(l, 1100.0)["pit"], "nothing under the middle")
	check(not StageGenerator.footing(l, 1200.0 - StageGenerator.FOOT + 1)["pit"], "one foot on the far edge")
	check_eq(StageGenerator.pit_behind(l, 1250.0)["x1"], 1200.0, "the pit just passed")
