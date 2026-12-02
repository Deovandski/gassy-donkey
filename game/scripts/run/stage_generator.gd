class_name StageGenerator
## Builds a stage's layout from its settings in data/worlds.json and its seed. The same seed always gives
## the same stage, so stages can be learned and the tests can check them.
##
## Layout (all x in pixels from the start, y in pixels from the top of the screen):
##   length: the finish line's x
##   ground: [{x0, x1, water, pit}]  the floor, in pieces; water pieces slow the donkey down (2016 idea:
##           "water levels ... to allow multiple paths"); pit pieces are holes (#8: Deo chose "Add pits"),
##           each narrow enough for a single jump at rank 1 at the speed the donkey has there
##   platforms: [{x0, x1, tier}]  tier 1 and 2 levels above the floor (double jump to go up, swipe down to drop)
##   things: [{type, x, tier}]  obstacles and enemies from the stage's "things" counts
##   gas: [{x, y}]  corn or beans, exactly "gas_items" of them
##   tigers: [x]  where a tiger waits on the floor (2016: jump over it, then fart it away)
##   mosquitoes: [x]  where a mosquito starts chasing (2014: it "follows the donkey when not running")

const PX_PER_M := 40.0
const FLOOR_Y := 610.0
## Top of each level: floor, tier 1, tier 2.
const TIER_Y := [610.0, 440.0, 280.0]
const START_CLEAR := 700.0
const END_CLEAR := 500.0
const MIN_THING_GAP := 330.0
const TIGER_CLEAR := 1100.0
## The run's jump numbers, here so the generator can size pits fairly (run.gd uses the same constants).
const GRAVITY := 2200.0
const JUMP_HEIGHT := 165.0
## The donkey keeps its footing while either foot (this far from its middle) is on the floor.
const FOOT := 25.0
## Pits: their width a donkey must jump, as a share of a rank-1 single jump at the speed there.
const PIT_SHARE := [0.4, 0.65]
## Room kept clear around a pit: before it (a run-up), after it (where a fallen donkey comes back).
const PIT_BEFORE := 500.0
const PIT_AFTER := 400.0


## speed: the "speed" settings from data/worlds.json (pits are sized for it).
static func generate(stage: Dictionary, things_data: Dictionary, speed: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(stage.get("seed", 1))
	var length := float(stage["length_m"]) * PX_PER_M
	var layout := {"length": length, "ground": [], "platforms": [], "things": [], "gas": [], "tigers": [], "mosquitoes": []}

	# Tigers and mosquitoes at fixed shares of the stage, nudged by the seed.
	var tigers := int(stage.get("tigers", 0))
	for i in tigers:
		var share := 0.5 if tigers == 1 else 0.35 + 0.45 * i / float(tigers - 1)
		layout["tigers"].append(roundf(length * share + rng.randf_range(-200, 200)))
	var mosquitoes := int(stage.get("mosquitoes", 0))
	for i in mosquitoes:
		layout["mosquitoes"].append(roundf(length * (0.2 + 0.7 * (i + 0.5) / mosquitoes) + rng.randf_range(-150, 150)))

	# Floor with water pools (never right before a tiger, which needs dry floor to chase on).
	var x := -1400.0
	var water_chance := float(stage.get("water_chance", 0.0))
	while x < length + 1400:
		var run := rng.randf_range(900, 1700)
		layout["ground"].append({"x0": x, "x1": x + run, "water": false, "pit": false})
		x += run
		if x > START_CLEAR + 400 and x < length - END_CLEAR - 600 and rng.randf() < water_chance and not _near_tiger(layout, x, 500):
			var pool := rng.randf_range(260, 520)
			layout["ground"].append({"x0": x, "x1": x + pool, "water": true, "pit": false})
			x += pool

	# Platforms: tier 1 runs, sometimes with a shorter tier 2 run above.
	x = START_CLEAR + rng.randf_range(100, 400)
	var platform_chance := float(stage.get("platform_chance", 0.0))
	while x < length - END_CLEAR - 600:
		if rng.randf() < platform_chance:
			var w := rng.randf_range(520, 1100)
			layout["platforms"].append({"x0": x, "x1": x + w, "tier": 1})
			if w > 700 and rng.randf() < 0.45:
				var w2 := rng.randf_range(300, w - 300)
				var x2 := x + rng.randf_range(150, w - w2)
				layout["platforms"].append({"x0": x2, "x1": x2 + w2, "tier": 2})
			x += w + rng.randf_range(350, 750)
		else:
			x += rng.randf_range(400, 800)

	_add_pits(layout, stage, speed)

	# Things: shuffled, spread evenly with some jitter, kept out of the water and away from tigers.
	var bag: Array[String] = []
	var counts: Dictionary = stage.get("things", {})
	for type in counts:
		for i in int(counts[type]):
			bag.append(type)
	_shuffle(bag, rng)
	var usable_start := START_CLEAR + 200
	var usable := length - END_CLEAR - usable_start
	var spacing := usable / maxf(1, bag.size())
	var last_x := -INF
	for i in bag.size():
		var type := bag[i]
		var tx := usable_start + spacing * (i + 0.5) + rng.randf_range(-0.25, 0.25) * spacing
		tx = _dry_x(layout, tx, float(things_data.get(type, {}).get("w", 80)))
		if tx - last_x < MIN_THING_GAP:
			tx = last_x + MIN_THING_GAP
		if tx > length - END_CLEAR or _near_tiger(layout, tx, TIGER_CLEAR) or _in_water(layout, tx, 120) or _near_pit(layout, tx):
			continue
		var tier := 0
		var over := _platform_over(layout, tx, 1)
		if type == "hive" and over:
			type = "rock_small"  # a hive needs open sky above the floor
		elif over and (type == "snake" or type == "rattlesnake" or type == "rock_small") and rng.randf() < 0.35:
			tier = 1
		layout["things"].append({"type": type, "x": roundf(tx), "tier": tier})
		last_x = tx

	# Gas items: rows along the floor between things, rows on platforms, and arcs over things.
	var want := int(stage.get("gas_items", 0))
	var spots: Array = []
	for p in layout["platforms"]:
		var y: float = TIER_Y[int(p["tier"])] - 60.0
		var n := clampi(int((p["x1"] - p["x0"]) / 260.0), 1, 3)
		var cx: float = (p["x0"] + p["x1"]) / 2.0
		for k in n:
			spots.append({"x": roundf(cx + (k - (n - 1) / 2.0) * 90.0), "y": y, "pref": 2})
	for t in layout["things"]:
		if int(t["tier"]) == 0 and t["type"] != "hive":
			spots.append({"x": t["x"], "y": FLOOR_Y - 190.0, "pref": 1})
	var gx := START_CLEAR - 300
	while gx < length - END_CLEAR:
		if not _thing_near(layout, gx, 160) and not _in_water(layout, gx, 0) and not _in_pit(layout, gx, 100):
			spots.append({"x": roundf(gx), "y": FLOOR_Y - 55.0, "pref": 0})
		gx += 260
	# A mix: about 40% on platforms (the reward for the high path), 30% over things, 30% on the floor;
	# any share that runs short is filled from the others.
	_shuffle(spots, rng)
	var by_pref := {0: [], 1: [], 2: []}
	for spot in spots:
		by_pref[spot["pref"]].append(spot)
	var take: Array = []
	var shares := {2: roundi(want * 0.4), 1: roundi(want * 0.3)}
	shares[0] = want - shares[2] - shares[1]
	for pref in [2, 1, 0]:
		take.append_array(by_pref[pref].slice(0, shares[pref]))
	var rest: Array = []
	for pref in [0, 1, 2]:
		rest.append_array(by_pref[pref].slice(shares[pref]))
	take.append_array(rest.slice(0, maxi(0, want - take.size())))
	take.sort_custom(func(a, b): return a["x"] < b["x"])
	for s in take:
		layout["gas"].append({"x": s["x"], "y": s["y"]})
	return layout


## Cuts holes in the dry floor. Uses its own random numbers, so adding pits leaves the rest of a stage's
## layout as it was. Pits keep away from the start and finish, water, tigers (a chasing tiger runs on the
## floor) and the ends of platforms (running off one should land on floor).
static func _add_pits(layout: Dictionary, stage: Dictionary, speed: Dictionary) -> void:
	var chance := float(stage.get("pit_chance", 0.0))
	if chance <= 0.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(stage.get("seed", 1)) * 7 + 3
	var length: float = layout["length"]
	var x := START_CLEAR + 600 + rng.randf_range(0, 400)
	while x < length - END_CLEAR - 900:
		if rng.randf() < chance:
			var w := pit_width(stage, speed, x) * rng.randf_range(PIT_SHARE[0], PIT_SHARE[1]) + FOOT * 2
			if _pit_fits(layout, x, x + w):
				_cut(layout, x, x + w)
				x += w + rng.randf_range(900, 1500)
				continue
		x += rng.randf_range(600, 1100)


## How far a rank-1 single jump carries the donkey at x (the speed there, the stage's gravity).
static func pit_width(stage: Dictionary, speed: Dictionary, x: float) -> float:
	var v0 := sqrt(2.0 * GRAVITY * JUMP_HEIGHT)
	var air := 2.0 * v0 / (GRAVITY * float(stage.get("gravity", 1.0)))
	return float(speed.get("base_px_s", 290)) * Progression.speed_factor(x / PX_PER_M, speed) * air


static func _pit_fits(layout: Dictionary, x0: float, x1: float) -> bool:
	if _in_water(layout, (x0 + x1) / 2, (x1 - x0) / 2 + 400):
		return false
	for t in layout["tigers"]:
		if x1 > t - 700 and x0 < t + 1800:
			return false
	for p in layout["platforms"]:
		if p["x1"] > x0 - 500 and p["x1"] < x1 + 50:
			return false
	for g in layout["ground"]:
		if g["pit"] and x1 > g["x0"] - 900 and x0 < g["x1"] + 900:
			return false
	return true


## Splits the floor piece under x0..x1 around a pit.
static func _cut(layout: Dictionary, x0: float, x1: float) -> void:
	var out: Array = []
	var added := false
	for g in layout["ground"]:
		if g["water"] or g["pit"] or g["x1"] <= x0 or g["x0"] >= x1:
			out.append(g)
			continue
		if g["x0"] < x0:
			out.append({"x0": g["x0"], "x1": x0, "water": false, "pit": false})
		if not added:
			out.append({"x0": x0, "x1": x1, "water": false, "pit": true})
			added = true
		if g["x1"] > x1:
			out.append({"x0": x1, "x1": g["x1"], "water": false, "pit": false})
	layout["ground"] = out


static func _in_pit(layout: Dictionary, x: float, margin: float) -> bool:
	for g in layout["ground"]:
		if g["pit"] and x > g["x0"] - margin and x < g["x1"] + margin:
			return true
	return false


## Too close to a pit for a thing: it needs a clear run-up before and room to come back after.
static func _near_pit(layout: Dictionary, x: float) -> bool:
	for g in layout["ground"]:
		if g["pit"] and x > g["x0"] - PIT_BEFORE and x < g["x1"] + PIT_AFTER:
			return true
	return false


## The pit at or just behind x (a donkey that fell may have drifted past its far edge).
static func pit_behind(layout: Dictionary, x: float) -> Dictionary:
	var best := {}
	for g in layout["ground"]:
		if g["pit"] and g["x0"] <= x + FOOT and (best.is_empty() or g["x0"] > best["x0"]):
			best = g
	return best


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


static func _near_tiger(layout: Dictionary, x: float, after: float) -> bool:
	for t in layout["tigers"]:
		if x > t - 500 and x < t + after:
			return true
	return false


static func _in_water(layout: Dictionary, x: float, margin: float) -> bool:
	for g in layout["ground"]:
		if g["water"] and x > g["x0"] - margin and x < g["x1"] + margin:
			return true
	return false


## Moves x past any water or pit it lands in.
static func _dry_x(layout: Dictionary, x: float, w: float) -> float:
	for g in layout["ground"]:
		if g["water"] and x + w / 2 > g["x0"] - 120 and x - w / 2 < g["x1"] + 120:
			return g["x1"] + 120 + w / 2
		if g["pit"] and x + w / 2 > g["x0"] - PIT_BEFORE and x - w / 2 < g["x1"] + PIT_AFTER:
			return g["x1"] + PIT_AFTER + w / 2
	return x


static func _platform_over(layout: Dictionary, x: float, tier: int) -> bool:
	for p in layout["platforms"]:
		if int(p["tier"]) == tier and x > p["x0"] - 60 and x < p["x1"] + 60:
			return true
	return false


static func _thing_near(layout: Dictionary, x: float, margin: float) -> bool:
	for t in layout["things"]:
		if absf(t["x"] - x) < margin:
			return true
	for t in layout["tigers"]:
		if absf(t - x) < margin + 100:
			return true
	return false


## The floor height at x: water sits a little lower (the donkey wades); a pit has no floor (y is far below).
static func floor_at(layout: Dictionary, x: float) -> Dictionary:
	for g in layout["ground"]:
		if x >= g["x0"] and x < g["x1"]:
			if g["pit"]:
				return {"y": FLOOR_Y + 5000.0, "water": false, "pit": true}
			return {"y": FLOOR_Y + (22.0 if g["water"] else 0.0), "water": g["water"], "pit": false}
	return {"y": FLOOR_Y, "water": false, "pit": false}


## The floor under a donkey at x: it keeps its footing while either foot is over floor.
static func footing(layout: Dictionary, x: float) -> Dictionary:
	var f := floor_at(layout, x)
	if not f["pit"]:
		return f
	for dx in [FOOT, -FOOT]:
		var side := floor_at(layout, x + dx)
		if not side["pit"]:
			return side
	return f
