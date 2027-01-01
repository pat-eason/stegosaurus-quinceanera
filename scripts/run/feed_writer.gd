class_name FeedWriter
extends RefCounted
## Works out what everybody posts, from who was let down and why. The lines are
## in data/estela_feed.json. Every complaint can be traced back to a guest.

const FRIENDS := ["dama", "chambelan", "regina", "lucia", "joaquin"]

var data: Dictionary
var stars := 3
var posts: Array = []
var reviews: Array = []
var clips: Array = []
var bio: Array = []
var counts: Array = []
var trending: Array = []

var _party: Dictionary
var _upset := {}
var _reasons: Array = []
var _here := {}
var _rnd := RandomNumberGenerator.new()


## The party: upset {guest: [reasons]}, landing {guest: where}, moments [names].
## Only guests in the family can be there, and only those with a puppet can talk
## to the camera.
static func write(party: Dictionary, present: Array, on_camera: Array) -> FeedWriter:
	var feed := FeedWriter.new()
	feed.data = Run.text("estela_feed")
	feed._party = party
	feed._upset = party.get("upset", {})
	feed._rnd.seed = int(party.get("seed", 1))
	feed._write(present, on_camera)
	return feed


func _mix(list: Array) -> Array:
	var all := list.duplicate()
	for i in range(all.size() - 1, 0, -1):
		var j := _rnd.randi_range(0, i)
		var kept: Variant = all[i]
		all[i] = all[j]
		all[j] = kept
	return all


func _any(list: Array) -> Variant:
	return list[_rnd.randi_range(0, list.size() - 1)]


func _name(who: String) -> String:
	return String(data.accounts[who].name).get_slice(" (", 0)


static func _rank(reason: String) -> int:
	return 0 if reason == "tail" else 1 if reason == "nibble" else 2


## Comments come as dictionaries, or as pairs where they need no more.
static func _comment(from: Variant) -> Dictionary:
	return {"by": from[0], "text": from[1]} if from is Array else from


func _post(from: Dictionary, happy: bool, about := {}, first: Array = [], called := "") -> Dictionary:
	var kept := {}
	var comments: Array = first.duplicate()
	for i in from.get("comments", []).size():
		var one := _comment(from.comments[i])
		if not _here.has(one.by) or (happy and one.by != "estela" and _upset.has(one.by)) or (one.has("after") and not kept.has(int(one.after))):
			continue
		kept[i] = true
		comments.append({"by": one.by, "text": String(one.text).replace("{name}", called)})
	return {"by": from.by, "app": data.accounts[from.by].app, "caption": String(from.caption).replace("{name}", called), "photo_name": from.get("photo", ""),
		"comments": comments, "mood": 1 if happy else -1, "about": about}


func _review(who: String, reason: String) -> void:
	var words: String
	if reason == "tail":
		words = data.tail.victim_says.get(who, data.tail.review)
	else:
		var key := "%s:%s" % [who, reason]
		if not data.let_down.has(key):
			return
		words = data.let_down[key].review
	reviews.append({"by": who, "about": {"guest": who, "reason": reason}, "text": words})


func _write(present: Array, on_camera: Array) -> void:
	var bad: Array = _upset.keys()
	var many := bad.size()
	stars = 3 if many == 0 else 2 if many <= 2 else 1
	for who: String in bad:
		for reason: String in _upset[who]:
			_reasons.append(reason if reason == "tail" else "%s:%s" % [who, reason])
	for who: String in ["estela"] + present + data.always_there + data.outside:
		_here[who] = true
	# One grumble for each guest let down, the easiest to see first.
	var most := 2 if many <= 2 else 5 if many <= 5 else 8
	var grumbles := []
	var used := {}
	var order := bad.duplicate()
	order.sort_custom(func(a: String, b: String) -> bool: return _upset[a].map(_rank).min() < _upset[b].map(_rank).min())
	for who: String in order:
		var why: Array = _upset[who].duplicate()
		why.sort_custom(func(a: String, b: String) -> bool: return _rank(a) < _rank(b))
		var wrote := {}
		if grumbles.size() < most:
			var about := {"guest": who, "reason": why[0]}
			if why[0] == "tail":
				var landed: String = _party.get("landing", {}).get(who, "")
				var key := landed if data.tail.by_landing.has(landed) and not used.has(landed) else "any"
				if not used.has(key):
					used[key] = true
					var says: Dictionary = data.tail.victim_says
					wrote = _post(data.tail.any if key == "any" else data.tail.by_landing[key], false, about, [{"by": who, "text": says[who]}] if says.has(who) else [], _name(who))
			elif data.let_down.has("%s:%s" % [who, why[0]]):
				wrote = _post(data.let_down["%s:%s" % [who, why[0]]], false, about)
		if wrote.is_empty():
			_review(who, why[0])
		else:
			grumbles.append(wrote)
		for reason: String in why.slice(1):
			_review(who, reason)
	# Happy posts fill it up to ten.
	var want := 10 - 2 - grumbles.size()
	var happy := []
	var add := func(from: Dictionary) -> void:
		if from.is_empty() or happy.size() >= want or not _here.has(from.by):
			return
		if happy.any(func(h: Dictionary) -> bool: return h.photo_name == from.photo):
			return
		happy.append(_post(from, true))
	var moments: Array = _mix(_party.get("moments", []).filter(func(m: String) -> bool: return data.moments.has(m) and _fits(data.moments[m]) and m != "ribbon"))
	for moment: String in moments.slice(0, maxi(1, ceili(want / 2.0))):
		add.call(data.moments[moment])
	if stars == 1:
		add.call(_any(data.small_good_things))
	for who: String in _mix(present).filter(func(w: String) -> bool: return not _upset.has(w)):
		if data.happy.has(who) and _fits(data.happy[who]):
			add.call(data.happy[who])
		elif data.happy_not_perfect.has(who) and stars < 3:
			add.call(data.happy_not_perfect[who])
	for from: Dictionary in _mix(data.small_good_things):
		add.call(from)
	var s := str(stars)
	var openers: Array = data.first_post[s].filter(func(p: Dictionary) -> bool: return _here.has(p.by) and not _upset.has(p.by))
	var top := _post(_any(openers if not openers.is_empty() else data.first_post[s]), stars > 1)
	if many >= 6:
		for one: Variant in data.argument:
			if _here.has(_comment(one).by):
				top.comments.append(_comment(one))
	var closing: Dictionary = _any(data.last_post[s])
	var last := _post(closing, true)
	if stars < 3: # Hers always ends on somebody being kind, sulking or not.
		last.comments = closing.comments.map(_comment).filter(func(c: Dictionary) -> bool: return _here.has(c.by))
	posts = [top] + _mix(grumbles + happy)
	if "ribbon" in _party.get("moments", []): # The one she never asked for, right before the end.
		posts.append(last)
		posts.append(_post(data.moments.ribbon, true))
	else:
		posts.append(last)
	_chatter(many)
	_interview(on_camera)
	var after: Dictionary = data.profile_after
	var said := int(after.apologies.start) + (many * int(after.apologies.per_let_down) if many else int(after.apologies.perfect))
	bio = [after.bio[s][0], after.bio.ribbon_line if "ribbon" in _party.get("moments", []) else after.bio.no_ribbon_line]
	counts = [["%d,%03d" % [said / 1000, said % 1000], "apologies"], after.purse[s], after.lamps[s]]
	for key: String in data.trending["if"]:
		if key in _reasons and trending.size() < 2:
			trending.append(data.trending["if"][key])
	trending = (trending + data.trending[s]).slice(0, 4)


func _fits(from: Dictionary) -> bool:
	var need: Dictionary = from.get("need", {})
	return int(need.get("min_stars", 1)) <= stars and not (need.has("no") and (need.no in _reasons or _upset.has(need.no)))


## One more voice from the crowd under most posts, never the same line twice.
func _chatter(many: int) -> void:
	var warm := _mix(data.extra_comments.glowing)
	var pool := _mix(data.extra_comments["glowing" if many == 0 else "mixed" if many <= 5 else "terrible"])
	for post: Dictionary in posts.slice(0, -1):
		if post.mood > 0 and stars < 3 and not post.comments.is_empty():
			continue
		var from := warm if post.mood > 0 and stars < 3 else pool
		for i in from.size():
			var by: String = from[i].by
			if by != post.by and not post.comments.any(func(c: Dictionary) -> bool: return c.by == by):
				post.comments.append(from[i])
				from.remove_at(i)
				break


## Tito and his wooden spoon: something that went wrong, somebody happy, a
## parent, then Estela, among those who can be filmed.
func _interview(on_camera: Array) -> void:
	var landed: Array = _party.get("landing", {}).values()
	var can: Array = data.interviews.filter(func(c: Dictionary) -> bool:
		return c.who in on_camera and _here.has(c.who) and c.stars.any(func(n: float) -> bool: return int(n) == stars) \
			and not (c.has("unless") and _upset.has(c.unless)) and (not c.has("if") or c["if"] in _reasons) and (not c.has("landing") or c.landing in landed))
	var take := func(wanted: Callable) -> void:
		var list := can.filter(func(c: Dictionary) -> bool: return wanted.call(c) and not clips.any(func(o: Dictionary) -> bool: return o.who == c.who))
		if not list.is_empty():
			clips.append(_any(list))
	for i in 3:
		take.call(func(c: Dictionary) -> bool: return c.has("if") and c.who != "papa")
	for i in 2:
		take.call(func(c: Dictionary) -> bool: return not c.has("if") and c.who not in ["papa", "estela"])
	take.call(func(c: Dictionary) -> bool: return c.who == "papa")
	take.call(func(c: Dictionary) -> bool: return c.who == "estela")
