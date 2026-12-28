extends RefCounted
## Each world's signal can be recovered by observation or combat. Neither a
## change of era nor reading a stone before taking the job can lock it out.
const TINT := Color("#89ffcd")
const BOONS := ["Windschritt", "Ausdauer", "Fokus"]
const UNLOCK := [1, 3, 6]
const BONUS := ["+8 % Lauftempo", "+12 % Ausdauerregeneration", "−6 % Abklingzeit für Fähigkeiten"]
const STORIES := {
	"auralis": ["Das versunkene Dorf", "Unter der Wiese schlägt eine Glocke. Ilka sucht den Namen des alten Dorfes.", "Im Glockenrand steht „Lindenfurt“. Ilka zeichnet das Dorf wieder in die Karte."],
	"frostspire": ["Seil im Schnee", "Am Pass hängt ein gerissenes Seil. Eine Bergführerin wartet auf ihren Bruder.", "Drei Knoten weisen zum Notlager. Beide Geschwister sitzen wieder am Feuer."],
	"emberforge": ["Die letzte Schicht", "Aus dem erkalteten Stollen klopft es noch immer im Takt der Schmiede.", "Hinter dem Ofen finden die Lehrlinge das letzte Werk ihres Meisters."],
	"tideglass": ["Salzpost", "Am Strand liegt eine Flasche mit leerem Papier. Im Glas glitzert Salz.", "Im Feuerschein wird die Tinte sichtbar. Das Riff hat eine sichere Durchfahrt."],
	"verdant": ["Das grüne Dach", "Eine Sammlerin hat ihre Saat verloren. Ohne sie wird das Blätterdach lichter.", "Die Kapseln sind heil. Schon im ersten Regen öffnen sich die Samen."],
	"umbral": ["Laternen im Moor", "Nachts führt eine Reihe blauer Lichter die Reisenden tief in den Sumpf.", "Der alte Steg ist gefunden. Die Laternen markieren nun festen Boden."],
	"sunscar": ["Der stille Brunnen", "Seit dem Sandsturm klingt der Brunnen hohl. Woher kam früher das Wasser?", "Ein zugeschütteter Kanal speist die Zisterne wieder."],
	"celestial": ["Der Fall des Lots", "Eine Kartografin verlor ihr Lot im Aufwind. Ohne es fehlt ihr die Höhe der Insel.", "Die Markierungen verraten die Flughöhe. Morgen landen die ersten Händler."],
	"hyper-dimension": ["Die vierte Tür", "Der Bote kehrt durch jede Tür ins gleiche Zimmer zurück.", "Das gespiegelte Siegel löst die Schleife. Der Bote liefert seinen Brief ab."],
	"quantum-realms": ["Doppelbild", "Zwei Funksprüche tragen dieselbe Kennung. Welche Station braucht Hilfe?", "Ein Echo kam aus der Zukunft. Die Station hat jetzt Zeit zu evakuieren."],
	"devil-haze-sky": ["Ballast", "Ein Luftschiff sinkt im roten Nebel. Die Besatzung sieht keinen Landeplatz.", "Die Mannschaft erkennt das Leitsignal und landet auf dem oberen Felsband."],
	"endworld": ["Nach dem Ende", "Am äußersten Rand sendet jemand die ersten Worte des Nexus.", "Die Antwort kommt aus Auralis. Der Kreis der Wachen schließt sich."],
	"unterwelt": ["Pfand des Fährmanns", "Ein namenloser Schatten kann die Überfahrt nicht bezahlen.", "Der Fährmann erkennt das Zeichen auf der Münze und holt den Schatten heim."],
	"ueberwelt": ["Der lange Schatten", "Ein fremder Schatten wandert jeden Mittag über die Felder.", "Eine schwebende Insel zieht vorbei. Die Ernte ist sicher."],
	"himmel": ["Feder der Wache", "Vor dem Himmelstor liegt eine einzelne Feder aus Glas.", "Ihr Schliff passt zur zerbrochenen Linse. Die Torwache sieht wieder weit."],
	"hoelle": ["Ascheregen", "Glühende Asche dringt durch die Schlitze der letzten Zuflucht.", "Die Schleusen schließen sich. Zum ersten Mal bleibt der Boden kühl."],
	"daemonenwelt": ["Der alte Pakt", "Eine Unterschrift fehlt unter dem Waffenstillstand der beiden Häuser.", "Die letzte Rune bezeugt den Schwur. Die Grenze bleibt offen."],
	"fantasia": ["Geraubte Farben", "Ein Kind malt einen Regenbogen und findet kein Blau mehr.", "Ein Splitter fängt das Himmelslicht ein. Das Kind malt ein Meer."],
	"selene": ["Der zweite Abdruck", "Neben der ersten Mondspur verläuft eine zweite. Die Landeliste nennt nur einen Piloten.", "Die Spur stammt vom Rettungsanzug. Die Basis nimmt ihn ins Archiv auf."],
	"xeno-prime": ["Leuchtende Saat", "Die Sporen schweben gegen den Wind. Im Lager fürchtet man eine Plage.", "Das Leuchten folgt den Wurzeln. Die Kolonie baut ihren Weg um das Nest herum."],
	"borealis": ["Das blaue Band", "Im Polarlicht wiederholt sich ein alter Ruf der Wetterstation.", "Die Forscher lesen die Warnung und bringen ihre Zelte vor dem Sturm in Sicherheit."],
	"ferrum": ["Rost im Blut", "Eine rote Spur zieht sich von der Gießerei bis zum Trinkwasser.", "Das gebrochene Rohr ist gefunden. Der Filter glüht wieder weiß."],
	"thalassa": ["Stille Bojen", "Die Bojen vor dem Riff sind verstummt. Draußen warten drei Boote.", "Der Leuchtturm übernimmt den Takt. Alle drei Boote laufen ein."],
	"vespera": ["Eine Stunde fehlt", "Der Schatten der Sonnenuhr überspringt jeden Abend denselben Stein.", "Ein verborgener Mond erklärt die Lücke. Die Karawane stellt die Uhren neu."]
}
enum { WAITING, TRACE, SEARCH, RETURN, LIT }
var game: Node3D
var stages := {}
var kills := {}
var boon := -1
var all_boons := false
var hunt := false
var stones: Array = []
var signal_mesh: MeshInstance3D
var halo: MeshInstance3D

func _init(owner: Node3D) -> void:
	game = owner

func id() -> String:
	return str(game.worlds[game.selected_world].id)

func stage() -> int:
	return int(stages.get(id(), WAITING))

func total() -> int:
	return stages.values().count(LIT)

func has_boon(i: int) -> bool:
	return boon == i or all_boons

func to_save() -> Dictionary:
	return {"stages": stages, "kills": kills, "hunt": hunt, "boon": boon,
		"hour": game.solar.hour, "running": game.solar.running,
		"ambience": game.soundscape.ambience, "effects": game.soundscape.effects}

static func _number(value: Variant, fallback: float, limit: float) -> float:
	if (value is float or value is int) and value >= 0 and value <= limit: return float(value)
	return fallback

func load_save(raw: Variant) -> void:
	var data: Dictionary = raw if raw is Dictionary else {}
	stages.clear()
	kills.clear()
	for key in STORIES:
		var step: Variant = data.stages.get(key) if data.get("stages") is Dictionary else null
		if _number(step, 0, LIT) >= 1 and int(step) == step:
			stages[key] = int(step)
			if step == SEARCH and data.get("kills") is Dictionary and _number(data.kills.get(key), 0, 1) == 1: kills[key] = 1
	var pick := _number(data.get("boon"), -1, BOONS.size() - 1)
	boon = int(pick) if pick == int(pick) else -1
	all_boons = total() == STORIES.size()
	if boon >= 0 and total() < UNLOCK[boon]: boon = -1
	hunt = data.get("hunt") if data.get("hunt") is bool else false
	game.solar.hour = fposmod(_number(data.get("hour"), 12, 24), 24.0)
	game.solar.running = data.running if data.get("running") is bool else true
	game.soundscape.ambience = _number(data.get("ambience"), .55, 1)
	game.soundscape.effects = _number(data.get("effects"), .65, 1)

func bind() -> void:
	stones.clear()
	for entry in game.open_world.pois:
		if entry.kind == "shrine": stones.append(entry)
	var origin: Vector3 = game.solar.hearth()
	stones.sort_custom(func(a, b): return origin.distance_squared_to(a.position) < origin.distance_squared_to(b.position))
	var gem := PrismMesh.new()
	gem.size = Vector3(.74, 1.0, .74)
	var ring := TorusMesh.new()
	ring.inner_radius = .79
	ring.outer_radius = .85
	ring.rings = 28
	ring.ring_segments = 6
	signal_mesh = _light(gem)
	halo = _light(ring)
	signal_mesh.rotation.z = PI
	halo.rotation.x = PI * .5
	update_marker()

func _light(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = TINT
	mat.emission_enabled = true
	mat.emission = TINT
	mat.emission_energy_multiplier = 1.5
	node.material_override = mat
	game.world_root.add_child(node)
	return node

func target() -> Variant:
	if game.dungeons.inside() or game.warp.active(): return null
	match stage():
		TRACE: return stones[0].position if stones.size() >= 2 else null
		SEARCH:
			if not hunt: return stones[1].position if stones.size() >= 2 else null
			var best: Variant = null
			var distance := INF
			for enemy in game.patrols:
				if not _patrol(enemy) or enemy.health <= 0 or not is_instance_valid(enemy.body): continue
				var d: float = game.player.position.distance_squared_to(enemy.body.position)
				if d < distance:
					distance = d
					best = enemy.body.position
			return best
		RETURN: return game.solar.hearth()
	return null

func _patrol(enemy: Dictionary) -> bool:
	return enemy.has("respawn_at") and not enemy.has("dungeon") and not enemy.get("scripted", false)

func update_marker() -> void:
	if not is_instance_valid(signal_mesh): return
	var at: Variant = target()
	var lit := stage() == LIT
	if lit: at = game.solar.hearth()
	signal_mesh.visible = at != null and (not game.photo or lit)
	halo.visible = signal_mesh.visible
	if at == null: return
	var pos: Vector3 = at + Vector3.UP * (2.45 if lit else 4.0)
	signal_mesh.position = pos
	halo.position = pos
	halo.rotation.y = game.camera_rig.rotation.y
	signal_mesh.rotation.y = 0 if game.reduced_motion else float(game.clock) * 1.4

func task() -> String:
	match stage():
		TRACE: return "Ersten Erinnerungsstein lesen"
		SEARCH:
			if hunt: return "Patrouillen besiegen · %d/2" % int(kills.get(id(), 0))
			return "Zweiten Stein lesen" if game.solar.is_night() else "Zweiter Stein · 19–05 Uhr"
		RETURN: return "Signal am Lagerfeuer entzünden"
	return ""

func markers() -> Array:
	var at: Variant = target()
	return [] if at == null else [[at, TINT, 6.0, "Sternwacht"]]

func guidance() -> String:
	var at: Variant = target()
	if at == null: return ""
	return "%s %s · %.0f m" % [game._bearing(at), task(), game.player.position.distance_to(at)]

func _advance(step: int) -> void:
	stages[id()] = step
	if step == RETURN: kills.erase(id())
	if step == LIT:
		if total() == 1: boon = 0
		all_boons = total() == STORIES.size()
		game._grant_xp(150)
		game.fx.sparks(game.solar.hearth() + Vector3.UP, TINT, true)
	game.notice = str(STORIES[id()][2]) if step == LIT else "Sternwacht · " + task()
	if step == LIT:
		if total() == 12: game.notice += " · Lagerküche verbessert!"
		if all_boons: game.notice += " · Alle drei Segen wirken zusammen!"
	game.soundscape.cue("glass")
	game.immersion_wake = game.clock
	update_marker()
	game._save_progress()

func accept() -> void:
	if stage() == WAITING and stones.size() >= 2: _advance(TRACE)

func read(entry: Dictionary) -> void:
	if stones.size() < 2: return
	if stage() == TRACE and entry == stones[0]:
		_advance(SEARCH)
	elif stage() == SEARCH and entry == stones[1]:
		if game.solar.is_night(): _advance(RETURN)
		else: game.notice = "Die Spur erscheint zwischen 19 und 5 Uhr. Raste am Feuer oder besiege zwei Patrouillen."

func defeat(enemy: Dictionary) -> void:
	if stage() != SEARCH or not _patrol(enemy) or game.dungeons.inside(): return
	if kills.get(id(), 0) == 1: _advance(RETURN)
	else:
		kills[id()] = 1
		game._save_progress()

func nearby() -> bool:
	return game.health > 0 and not game.dungeons.inside() and not game.warp.active() and not game.riding.riding() and not game.aircraft.flying() and not game.vehicles.driving() and game.player.position.distance_to(game.solar.hearth()) <= 3.2

func prompt() -> String:
	if not _closest(): return ""
	return "E / Y · Signal entzünden" if stage() == RETURN else "E / Y · Am Feuer rasten"

func _closest() -> bool:
	if not nearby(): return false
	var friend: Dictionary = game.companions._nearest()
	return friend.is_empty() or game.player.position.distance_squared_to(game.solar.hearth()) <= game.player.position.distance_squared_to(friend.root.position)

func interact() -> bool:
	if not _closest(): return false
	if stage() == RETURN: _advance(LIT)
	else: game.watch_panel.open_camp()
	return true

func safe() -> bool:
	return nearby() and not game.safety._foe_near(game.solar.FIRE_XZ) and game.clock - game.combat.flinch_at > 4.0

func rest(hour: int) -> bool:
	if hour not in [6, 12, 18, 22] or not safe(): return false
	game.solar.hour = float(hour)
	game.solar.apply(true)
	game.health = game._max_health(game._player_level())
	game.combat.stamina = game.combat.CombatRules.MAX_STAMINA
	game.soundscape.cue("glass", .4, .8)
	game.notice = "Ausgeruht · " + game.solar.time_text()
	game._save_progress()
	return true
