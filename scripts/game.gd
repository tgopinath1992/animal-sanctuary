class_name SanctuaryGame
## All rules of Animal Sanctuary. No drawing and no input here, so tests can play it.
## Animals come in, get what they need step by step, and go free. Nobody is ever kept.

signal achievement(id: String)
signal arrived(a: Dictionary)
signal freed(a: Dictionary, coins: float, first: bool)

const SAVE_VERSION := 1
var cfg: Dictionary
var wallet := BTWallet.new()
var upgrades: BTLevels
var stats := BTStats.new()
var achievements: BTAchievements
var place := 0
var wild := 0
## How many of each kind are free again.
var free := {}
## Animals in care: id, who, needs (in order), at, rest (seconds), trust 0 to 1.
var pens: Array = []
var _place_of := {}
var _next := 0.5
var _next_id := 1
var _hand := 0.0

func _init() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://configurations/game.json"))
	for a in cfg.animals:
		_place_of[a.id] = int(a.place)
	upgrades = BTLevels.new(cfg.upgrades)
	achievements = BTAchievements.new(cfg.achievements)
	achievements.unlocked.connect(func(id: String) -> void: achievement.emit(id))

func space() -> int:
	return int(cfg.places[place].space)

func home_of(who: String) -> int:
	return _place_of[who]

func worth(who: String) -> float:
	return float(cfg.places[_place_of[who]].worth)

func stars(who: String) -> int:
	var n: int = free.get(who, 0)
	return 3 if n >= 15 else (2 if n >= 5 else (1 if n >= 1 else 0))

func bonus() -> float:
	return (1.0 + 0.25 * upgrades.level("fame")) * pow(1.5, wild)

## What the freed animals of one kind bring each second. More animals help, but less and less.
func brings(who: String, n: int) -> float:
	return worth(who) * float(cfg.donate) * sqrt(n) * [0.0, 1.0, 2.0, 4.0][3 if n >= 15 else (2 if n >= 5 else (1 if n >= 1 else 0))]

func rate() -> float:
	var v := 0.0
	for who in free:
		v += brings(who, free[who])
	return v * bonus()

func gift(a: Dictionary) -> float:
	return worth(a.who) * float(cfg.gift) * (0.5 + 0.5 * a.trust) * bonus()

func rest_time() -> float:
	return float(cfg.rest) * pow(0.84, upgrades.level("comfort"))

func arrive_time() -> float:
	return float(cfg.arrive) * pow(0.84, upgrades.level("van"))

func hand_time() -> float:
	return 2.2 * pow(0.82, maxi(upgrades.level("keepers"), 1))

## The vet knows what these animals need.
func is_marked(a: Dictionary) -> bool:
	return upgrades.level("nurse") >= 3 or home_of(a.who) < upgrades.level("nurse")

func is_strong(a: Dictionary) -> bool:
	return a.at >= a.needs.size() and a.rest <= 0.0

## What it needs now, or "" while it rests or when it is strong.
func need(a: Dictionary) -> String:
	return "" if a.rest > 0.0 or a.at >= a.needs.size() else a.needs[a.at]

func add(who: String) -> Dictionary:
	var list := []
	for i in int(cfg.places[_place_of[who]].steps):
		var n: String = cfg.needs.pick_random()
		while not list.is_empty() and list[-1] == n:
			n = cfg.needs.pick_random()
		list.append(n)
	var a := {"id": _next_id, "who": who, "needs": list, "at": 0, "rest": 1.0, "trust": 0.4}
	_next_id += 1
	pens.append(a)
	arrived.emit(a)
	return a

## Gives one thing. The right one makes it stronger. A wrong one only costs a little trust.
func care(a: Dictionary, thing: String) -> bool:
	var n := need(a)
	if n == "":
		return false
	if thing != n:
		a.trust = maxf(a.trust - 0.15, 0.0)
		a.rest = 0.8
		return false
	a.at += 1
	a.trust = minf(a.trust + 0.6 / a.needs.size(), 1.0)
	a.rest = rest_time()
	stats.add("cared")
	return true

func let_go(a: Dictionary) -> bool:
	if a.is_empty() or not is_strong(a):
		return false
	var v := gift(a)
	wallet.add("coins", v)
	pens.erase(a)
	var first := not free.has(a.who)
	free[a.who] = int(free.get(a.who, 0)) + 1
	stats.add("freed")
	stats.raise_to("kinds", free.size())
	if a.trust > 0.99:
		stats.add("trusted")
	freed.emit(a, v, first)
	return true

func can_move() -> bool:
	return place + 1 < cfg.places.size()

func move() -> bool:
	if not can_move() or not wallet.spend({"coins": float(cfg.places[place + 1].cost)}):
		return false
	place += 1
	stats.raise_to("place", place)
	_next = 0.5
	return true

func can_protect() -> bool:
	return not can_move() and wild < cfg.wild.size()

func protect() -> bool:
	if not can_protect() or not wallet.spend({"coins": float(cfg.wild[wild].cost)}):
		return false
	wild += 1
	stats.raise_to("wild", wild)
	return true

## Newer places send more animals, and kinds that were never here come first.
func _who_comes() -> String:
	var open: Array = cfg.animals.filter(func(a: Dictionary) -> bool: return int(a.place) <= place)
	var new := open.filter(func(a: Dictionary) -> bool: return not free.has(a.id) and not pens.any(func(p: Dictionary) -> bool: return p.who == a.id))
	if not new.is_empty() and randf() < 0.6:
		return new.pick_random().id
	var best: Dictionary = open.pick_random()
	var other: Dictionary = open.pick_random()
	return best.id if int(best.place) >= int(other.place) else other.id

func tick(delta: float) -> void:
	wallet.add("coins", rate() * delta)
	for a in pens:
		a.rest = maxf(a.rest - delta, 0.0)
	_next -= delta
	if _next <= 0.0 and pens.size() < space():
		_next = arrive_time()
		add(_who_comes())
	achievements.check(stats)

## The keepers help on their own, once you have hired some. Returns what they did.
func help(seconds: float) -> Dictionary:
	if upgrades.level("keepers") == 0:
		return {}
	_hand -= seconds
	if _hand > 0.0:
		return {}
	var did := work()
	if not did.is_empty():
		_hand = hand_time()
	return did

## The next useful piece of work: let a strong animal go, or give one what it needs.
func work() -> Dictionary:
	for a in pens:
		if is_strong(a):
			let_go(a)
			return {"did": "free", "a": a}
	for a in pens:
		var n := need(a)
		if n != "":
			care(a, n)
			return {"did": "care", "a": a, "thing": n}
	return {}

func apply_offline(seconds: float) -> float:
	var v := rate() * seconds * 0.5
	wallet.add("coins", v)
	for a in pens:
		a.rest = 0.0
	return v

func to_dict() -> Dictionary:
	return {"wallet": wallet.to_dict(), "upgrades": upgrades.to_dict(), "stats": stats.values.duplicate(), "done": achievements.done.duplicate(), "place": place, "wild": wild, "free": free.duplicate(), "pens": pens.duplicate(true)}

func from_dict(d: Dictionary) -> void:
	wallet.from_dict(d.get("wallet", {}))
	upgrades.from_dict(d.get("upgrades", {}))
	for k in d.get("stats", {}):
		stats.values[k] = float(d.stats[k])
	achievements.from_dict(d.get("done", {}))
	place = clampi(int(d.get("place", 0)), 0, cfg.places.size() - 1)
	wild = clampi(int(d.get("wild", 0)), 0, cfg.wild.size())
	free = {}
	for who in d.get("free", {}):
		if _place_of.has(who) and int(d.free[who]) > 0:
			free[who] = int(d.free[who])
	pens = []
	for a in d.get("pens", []):
		if a is Dictionary and _place_of.has(a.get("who")) and pens.size() < space():
			var list: Array = a.get("needs", []).filter(func(n: Variant) -> bool: return cfg.needs.has(n))
			if not list.is_empty():
				pens.append({"id": _next_id, "who": a.who, "needs": list, "at": clampi(int(a.get("at", 0)), 0, list.size()), "rest": clampf(float(a.get("rest", 0.0)), 0.0, 10.0), "trust": clampf(float(a.get("trust", 0.4)), 0.0, 1.0)})
				_next_id += 1
