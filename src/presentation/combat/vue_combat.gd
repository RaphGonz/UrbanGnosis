extends Node2D
## Combat sur la carte, sans transition, positions fixes (formation.tscn, modifiable dans l'éditeur).
## Fait tourner le moteur (Combat), joue les événements avec les retours de feedback.json,
## montre les jauges, les menus Attaque / Tech / Objet / Mode / Passer et l'aperçu de la cible.

signal fini(resultat: String)
signal _cible_choisie(u: Unite)

const FORMATION := "res://src/presentation/combat/formation.tscn"

var c: Combat
var r: Registre
var vis := {}                ## Unite → Visuel
var cle := ""
var ennemis_ids: Array = []
var _file: Array = []        ## événements à jouer
var _joue := false
var _fini_emis := false
var _menu_pour: Unite = null
var _liste: Liste = null
var _sous_menu := false
var _curseurs := {}          ## perso → [index principal, index tech]
var _cible_mode := false
var _cible_action := ""
var _cibles: Array = []
var _cible_index := 0
var _maintien := 0.0
var _ui := CanvasLayer.new()
var _panneau := VBoxContainer.new()
var _info := Label.new()
var _lignes := {}            ## Unite → {nom, pv, pt, jauge}
var _snapshot := {}
var _caches: Array = []      ## nœuds de la carte cachés pendant le combat
var _auras := {}             ## Unite → Tween


func _ready() -> void:
	r = Donnees.registre
	z_index = 10
	_ui.layer = 20
	add_child(_ui)
	var fond := PanelContainer.new()
	fond.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fond.offset_left = -232
	fond.offset_top = -60
	fond.offset_right = -6
	fond.offset_bottom = -6
	fond.add_child(_panneau)
	_ui.add_child(fond)
	_info.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_info.offset_top = 6
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(_info)


func t(id: String) -> String:
	return Interface.t(id)


func regles() -> Dictionary:
	return Jeu.regles_presentation()


# --- Déroulement

## Joue le combat jusqu'à victoire, fuite ou abandon. Défaite : réessayer tout de suite, sans perte.
func jouer(p_ennemis: Array, p_cle: String) -> String:
	ennemis_ids = p_ennemis
	cle = p_cle
	var e: EtatPartie = Jeu.etat
	_snapshot = {pv = e.pv.duplicate(), pt = e.pt.duplicate(), inventaire = e.inventaire.duplicate(),
			equipe = e.equipe.duplicate()}
	_cacher_carte(true)
	while true:
		_installer()
		var res: String = await fini
		_desinstaller()
		if res != Combat.DEFAITE:
			_cacher_carte(false)
			queue_free()
			return res
		Audio.evenement("defaite")
		await Jeu.noter_defaite(cle)
		var i := await Interface.choisir(t("texte.ui.defaite"),
				[{texte = t("texte.ui.reessayer")}, {texte = t("texte.ui.quitter_titre")}], 0, false)
		e.pv = _snapshot.pv.duplicate()
		e.pt = _snapshot.pt.duplicate()
		e.inventaire = _snapshot.inventaire.duplicate()
		e.equipe = _snapshot.equipe.duplicate()
		if i != 0:
			_cacher_carte(false)
			Jeu.retour_titre()
			return res
	return ""


func _installer() -> void:
	var e: EtatPartie = Jeu.etat
	var mondes := Progression.mondes_finis(r, e)
	var formation: Node2D = load(FORMATION).instantiate()
	var heros := []
	for p in e.equipe:
		heros.append(Progression.unite_heros(r, e, p))
	var ennemis := []
	for id in ennemis_ids:
		ennemis.append(Fabrique.ennemi(r, id, mondes, heros.size()))
	for i in heros.size():
		heros[i].position = _place(formation, "Heros", i)
	for i in ennemis.size():
		ennemis[i].position = _place(formation, "Ennemis", i)
	formation.free()
	var multi := float(r.balance("defaite.mode_stagiaire_multi_degats_recus")) if e.stagiaire else 1.0
	c = Combat.new(r, Alea.new(randi()), Jeu.bus, heros, ennemis, {mode_attente = Options.mode_attente,
			multi_degats_recus_heros = multi, mondes_finis = mondes, inventaire = e.inventaire})
	Jeu.bus.ecouter(_evenement, -50)
	for u in heros + ennemis:
		var v := Visuel.creer(u.id)
		add_child(v)
		vis[u] = v
		v.position = u.position
		if u.camp == "heros":
			var depuis := _depuis_carte(heros.find(u))
			if depuis != Vector2.INF:
				v.global_position = depuis
				create_tween().tween_property(v, "position", u.position, 0.25)
			v.orienter(_centre(ennemis) - u.position)
		else:
			v.orienter(_centre(heros) - u.position)
			v.modulate.a = 0.0
			create_tween().tween_property(v, "modulate:a", 1.0, 0.2)
		v.jouer(Visuel.pose("combat_repos"))
		_ligne(u)
		if u.est_ko():
			_montrer_ko(u)
	_fini_emis = false
	for u in ennemis:
		if not u.id in e.bestiaire:
			e.bestiaire[u.id] = {faiblesse_connue = false}
	c.demarrer()
	_choisir_types()


## Règle choisir_type_debut (ex. Rosie saine) : roue des types avant que les jauges partent.
func _choisir_types() -> void:
	_joue = true
	for u in c.heros:
		var types := c.types_a_choisir(u)
		if types.is_empty():
			continue
		var element := IA.choisir_type(c, u)
		if not Jeu.combat_auto:
			element = await RoueTypes.choisir(self, vis[u].position + Vector2(0, -vis[u].taille / 2), types, u.type_actuel)
		if c == null:
			return
		c.choisir_type(u, element)
	_joue = false


func _place(formation: Node2D, prefixe: String, i: int) -> Vector2:
	var m := formation.get_node_or_null("%s%d" % [prefixe, i + 1])
	if m:
		return m.position
	return Vector2((-1 if prefixe == "Heros" else 1) * 80, -20 + 30 * i)


func _depuis_carte(i: int) -> Vector2:
	if Jeu.carte == null or Jeu.carte.joueur == null:
		return Vector2.INF
	var v: Array = Jeu.carte.joueur.visuels_equipe()
	return v[i].global_position if i < v.size() and v[i] else Vector2.INF


func _desinstaller() -> void:
	_fermer_menu()
	Jeu.bus.retirer(_evenement)
	var e: EtatPartie = Jeu.etat
	if c.etat == Combat.VICTOIRE or c.etat == Combat.FUITE:
		for u in c.heros:
			e.pv[u.id] = u.pv
			e.pt[u.id] = u.pt
	c.liberer()
	for v in vis.values():
		v.queue_free()
	vis.clear()
	for n in _panneau.get_children():
		n.queue_free()
	_lignes.clear()
	_auras.clear()
	_file.clear()
	_info.text = ""


func _cacher_carte(cacher: bool) -> void:
	if cacher:
		_caches = []
		if Jeu.carte and Jeu.carte.joueur:
			_caches = Jeu.carte.joueur.visuels_equipe().filter(func(v): return v != null)
		for m in (Jeu.carte.marqueurs() if Jeu.carte else []):
			if m.visuel and m.global_position.distance_to(global_position) < 4.0:
				_caches.append(m.visuel)
	for n in _caches:
		if is_instance_valid(n):
			n.visible = not cacher


func gagner() -> void:
	for u in c.ennemis:
		if not u.est_ko():
			c.mettre_ko(u, c.heros[0])


func _process(delta: float) -> void:
	if c == null or get_tree().paused:
		return
	_rafraichir_ui()
	queue_redraw()
	if _joue:
		return
	if not _file.is_empty():
		_jouer_file()
		return
	if c.etat != Combat.EN_COURS:
		if not _fini_emis:
			_fini_emis = true
			await _fin()
			fini.emit(c.etat)
		return
	if _menu_pour and not _menu_pour in c.file_prets:
		_fermer_menu()
	if Jeu.combat_auto and not c.file_prets.is_empty():
		_fermer_menu()
		c.executer(IA.choisir_heros(c, c.file_prets[0]))
		return
	if _menu_pour == null and not c.file_prets.is_empty() and not Interface.occupe:
		_menu(c.file_prets[0])
	c.menu_ouvert = _sous_menu or _cible_mode
	c.avancer(delta * Options.vitesse_combat)
	var fuite_ms := float(regles().get("fuite_maintien_ms", 1000))
	_maintien = _maintien + delta if Input.is_action_pressed("annuler") and not _sous_menu and not _cible_mode else 0.0
	if _maintien * 1000.0 >= fuite_ms and not c.est_combat_de_boss():
		_maintien = 0.0
		_fermer_menu()
		if c.fuir():
			Interface.notifier(t("texte.ui.fuite"))


func _unhandled_input(ev: InputEvent) -> void:
	if c == null:
		return
	if ev.is_action_pressed("vitesse"):
		Options.vitesse_combat = 2 if Options.vitesse_combat == 1 else 1
		Options.sauver()
		Interface.notifier("x%d" % Options.vitesse_combat, 0.8)
		get_viewport().set_input_as_handled()
		return
	if not _cible_mode:
		return
	if ev.is_action_pressed("bas") or ev.is_action_pressed("droite"):
		_cible_index = wrapi(_cible_index + 1, 0, _cibles.size())
		Audio.evenement("menu_curseur")
	elif ev.is_action_pressed("haut") or ev.is_action_pressed("gauche"):
		_cible_index = wrapi(_cible_index - 1, 0, _cibles.size())
		Audio.evenement("menu_curseur")
	elif ev.is_action_pressed("valider"):
		_cible_choisie.emit(_cibles[_cible_index])
	elif ev.is_action_pressed("annuler"):
		_cible_choisie.emit(null)
	else:
		return
	_apercu()
	get_viewport().set_input_as_handled()


# --- Menus du héros

func _menu(u: Unite) -> void:
	_menu_pour = u
	var mem: Array = _curseurs.get(u.id, [0, 0])
	while _menu_pour == u and c.etat == Combat.EN_COURS:
		var actions := c.actions_possibles(u)
		var techs := actions.filter(func(a): return a.type == Commande.COMPETENCE)
		var objets := actions.filter(func(a): return a.type == Commande.OBJET)
		var modes := actions.filter(func(a): return a.type == Commande.CHANGER_MODE)
		var attaque: String = r.balance("regles.action_attaque")
		var principal := [{texte = t("texte.ui.attaque"), id = "attaque"},
				{texte = t("texte.ui.tech"), id = "tech", actif = techs.size() > 1},
				{texte = t("texte.ui.objet"), id = "objet", actif = not objets.is_empty()}]
		if not modes.is_empty():
			principal.append({texte = t("texte.ui.mode"), id = "mode"})
		principal.append({texte = t("texte.ui.passer"), id = "passer"})
		var i := await _choisir(Interface.nom(u.id), principal, mem[0], false)
		if _menu_pour != u:
			return
		if i < 0:
			continue
		mem[0] = i
		_curseurs[u.id] = mem
		var cmd: Commande = null
		match principal[i].id:
			"attaque":
				cmd = await _avec_cible(u, attaque, Commande.COMPETENCE)
			"tech":
				_sous_menu = true
				var liste := techs.filter(func(a): return a.action != attaque)
				var j := await _choisir(t("texte.ui.tech"), liste.map(func(a): return {texte = Interface.nom(a.action),
						droite = "%d PT" % c.cout(a.action), actif = a.utilisable}), mem[1], true, liste, u)
				_sous_menu = false
				if j >= 0:
					mem[1] = j
					cmd = await _avec_cible(u, liste[j].action, Commande.COMPETENCE)
			"objet":
				_sous_menu = true
				var j := await _choisir(t("texte.ui.objet"), objets.map(func(a): return {texte = Interface.nom(a.action),
						droite = "x%d" % Jeu.etat.inventaire.get(a.action, 0)}), 0, true)
				_sous_menu = false
				if j >= 0:
					cmd = await _avec_cible(u, objets[j].action, Commande.OBJET)
			"mode":
				_sous_menu = true
				var j := await _choisir(t("texte.ui.mode"), modes.map(func(a): return {texte = Interface.nom(a.action),
						actif = a.utilisable}), 0, true)
				_sous_menu = false
				if j >= 0:
					cmd = Commande.creer(u, Commande.CHANGER_MODE, modes[j].action)
			"passer":
				cmd = Commande.creer(u, Commande.PASSER)
		if cmd and _menu_pour == u and u in c.file_prets:
			_fermer_menu()
			c.executer(cmd)
			return


func _choisir(titre: String, entrees: Array, index: int, annulable: bool, actions := [], u: Unite = null) -> int:
	if _liste:
		_liste.queue_free()
	_liste = Liste.new(titre, entrees, index)
	_liste.annulable = annulable
	_ui.add_child(_liste)
	_liste.reset_size()
	_liste.position = Vector2(6, get_viewport_rect().size.y - _liste.size.y - 6)
	if not actions.is_empty():
		var montrer := func(k):
			if k < actions.size() and actions[k].raison != "":
				_info.text = t("texte.ui.refus_" + actions[k].raison)
			else:
				_info.text = ""
		_liste.deplace.connect(montrer)
		montrer.call(index)
	var i: int = await _liste.choisir()
	if is_instance_valid(_liste):
		_liste.queue_free()
	_liste = null
	_info.text = ""
	return i


func _avec_cible(u: Unite, action: String, type: String) -> Commande:
	var d := r.obtenir(action)
	var ciblage: String = d.get("ciblage", "ennemi")
	var participants := c.partenaires(u, action) if type == Commande.COMPETENCE else []
	if ciblage in ["soi", "tous_allies", "tous_ennemis", "aleatoire"]:
		return Commande.creer(u, type, action, [u] if ciblage == "soi" else [], participants)
	_cibles = c.cibles_possibles(u, action)
	if _cibles.is_empty():
		return null
	_cible_action = action
	_cible_index = 0
	_cible_mode = true
	_apercu()
	var cible: Unite = await _cible_choisie
	_cible_mode = false
	_info.text = ""
	if cible == null:
		return null
	return Commande.creer(u, type, action, [cible], participants)


## Aperçu : zone touchée, coût et faiblesse connue de la cible.
func _apercu() -> void:
	if _cibles.is_empty():
		return
	var cible: Unite = _cibles[_cible_index]
	var texte := Interface.nom(cible.id)
	if r.obtenir(_cible_action).has("rang") and c.cout(_cible_action) > 0:
		texte += "   %d PT" % c.cout(_cible_action)
	var b: Dictionary = Jeu.etat.bestiaire.get(cible.id, {})
	var faiblesse: Variant = r.obtenir(cible.id).get("faiblesse") if cible.camp == "ennemis" else null
	if b.get("faiblesse_connue", false) and faiblesse != null:
		texte += "   %s %s" % [t("texte.ui.faible_a"), Interface.nom(faiblesse)]
	_info.text = texte
	queue_redraw()


func _fermer_menu() -> void:
	_menu_pour = null
	_sous_menu = false
	if _cible_mode:
		_cible_mode = false
		_cible_choisie.emit(null)
	if _liste:
		_liste.choisi.emit(-1)


# --- Affichage

func _ligne(u: Unite) -> void:
	if u.camp != "heros":
		return
	var h := HBoxContainer.new()
	var nom := Label.new()
	nom.text = Interface.nom(u.id)
	nom.custom_minimum_size.x = 56
	var pv := Label.new()
	pv.custom_minimum_size.x = 64
	var pt := Label.new()
	pt.custom_minimum_size.x = 36
	var jauge := ProgressBar.new()
	jauge.show_percentage = false
	jauge.custom_minimum_size = Vector2(50, 8)
	jauge.max_value = float(r.balance("atb.jauge_max"))
	jauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for n in [nom, pv, pt, jauge]:
		h.add_child(n)
	_panneau.add_child(h)
	_lignes[u] = {nom = nom, pv = pv, pt = pt, jauge = jauge}


func _rafraichir_ui() -> void:
	for u in _lignes:
		var l: Dictionary = _lignes[u]
		l.pv.text = "PV %d/%d" % [u.pv, u.pv_max()]
		l.pt.text = "PT %d" % u.pt
		l.jauge.value = u.jauge
		l.nom.modulate = Color(1, 0.9, 0.3) if u == _menu_pour else (Color(0.5, 0.5, 0.5) if u.est_ko() else Color.WHITE)


## Barres de PV des ennemis (sans chiffres) et aperçu de la zone.
func _draw() -> void:
	if c == null:
		return
	for u in c.ennemis:
		if u.est_ko() or not vis.has(u):
			continue
		var v: Visuel = vis[u]
		var w := maxf(16.0, v.largeur)
		var p := v.position + Vector2(-w / 2, -v.taille - 6)
		draw_rect(Rect2(p, Vector2(w, 3)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(p, Vector2(w * u.pv / maxf(1, u.pv_max()), 3)), Color(0.9, 0.2, 0.2))
	if _cible_mode and not _cibles.is_empty():
		var touchees := c.zone(_menu_pour, _cible_action, _cibles[_cible_index]) if _menu_pour else []
		for u in touchees:
			if vis.has(u):
				draw_arc(vis[u].position + Vector2(0, -vis[u].taille / 2), maxf(vis[u].largeur, vis[u].taille) * 0.6, 0, TAU, 24, Color(1, 0.9, 0.3, 0.8), 1.5)
		var principale: Unite = _cibles[_cible_index]
		if vis.has(principale):
			var pos: Vector2 = vis[principale].position + Vector2(0, -vis[principale].taille - 12)
			draw_colored_polygon(PackedVector2Array([pos, pos + Vector2(-4, -6), pos + Vector2(4, -6)]), Color(1, 0.9, 0.3))


# --- Événements et retours (feedback.json)

func _evenement(e: Dictionary) -> void:
	_file.append(e)


func _retour(nom: String) -> Dictionary:
	for rt in r.table("feedback.json").get("retours", []):
		if rt.evenement == nom:
			return rt
	return {}


func _jouer_file() -> void:
	_joue = true
	while not _file.is_empty():
		var e: Dictionary = _file.pop_front()
		await _jouer(e)
		_repliques(e)
	_joue = false


func _attendre(ms: float) -> void:
	if ms > 0.0:
		await get_tree().create_timer(ms / 1000.0 / Options.vitesse_combat).timeout


func _jouer(e: Dictionary) -> void:
	var rt := _retour(e.evenement)
	if "son" in rt.get("canaux", []):
		Audio.evenement(e.evenement)
	var acteur: Unite = e.get("acteur") if e.get("acteur") is Unite else null
	var cible: Unite = e.get("cible") if e.get("cible") is Unite else null
	match e.evenement:
		"action_debut":
			await _action(e, acteur)
		"degats_infliges":
			if acteur and acteur.camp == "heros" and cible and cible.camp == "ennemis":
				Jeu.etat.bestiaire[cible.id] = {faiblesse_connue = true}
			var ms := Formules.arret_image_ms(regles(), e.montant, e.pv_max, e.critique)
			_chiffre(cible, str(e.montant), Color.WHITE if e.multi_element >= 1.0 else Color(0.6, 0.6, 0.6),
					1.5 if e.critique else 1.0)
			_secouer(cible, 3.0, ms)
			if acteur:
				_secouer(acteur, 1.0, ms)
			_flash(cible)
			if vis.has(cible):
				vis[cible].jouer(Visuel.pose("combat_coup"))
			await _attendre(ms)
			if vis.has(cible) and not cible.est_ko():
				vis[cible].jouer(Visuel.pose("combat_repos"))
		"critique":
			_camera(3.0, 200.0)
		"faiblesse_touchee":
			_texte(cible, t("texte.ui.faible"), _couleur_element(e.element))
			await _attendre(150)
		"resistance":
			_texte(cible, t("texte.ui.resiste"), Color(0.6, 0.6, 0.6))
		"statut_applique":
			if cible:
				_texte(cible, Interface.nom(e.statut), Color(0.8, 0.6, 1.0))
		"statut_refuse":
			_texte(cible, t("texte.ui.refuse"), Color(0.7, 0.9, 1.0))
		"soin_recu":
			_chiffre(cible, "+%d" % e.montant, Color(0.4, 1.0, 0.5))
		"pv_perdus":
			_chiffre(cible, str(e.montant), Color(0.8, 0.5, 1.0))
		"ennemi_ko":
			await _attendre(float(rt.get("arret_ms", 120)))
			_ko(cible)
			if e.get("billets", 0) > 0:
				_texte(cible, "+%d" % e.billets, Color(1, 0.85, 0.3))
			await _attendre(float(rt.get("duree_ms", 400)) * 0.5)
		"ko_allie":
			_flash_ecran()
			await _attendre(float(rt.get("arret_ms", 150)))
			_montrer_ko(cible)
		"reanimation_recue":
			if vis.has(cible):
				vis[cible].rotation = 0.0
				vis[cible].modulate = Color.WHITE
		"type_change":
			if vis.has(cible):
				vis[cible].couleur = _couleur_element(e.nouveau)
				vis[cible].queue_redraw()
				_texte(cible, Interface.nom(e.nouveau), vis[cible].couleur)
				_changement_type(cible, vis[cible].couleur, rt)
		"attaque_preparee", "charge_debut":
			_texte(acteur, t("texte.ui.prepare"), Color(1, 0.5, 0.3))
			_aura(acteur, true)
			await _attendre(float(rt.get("duree_ms", 800)))
		"charge_annulee":
			_aura(acteur, false)
			_texte(acteur, t("texte.ui.charge_annulee"), Color(0.7, 0.9, 1.0))
		"phase_change":
			_camera(4.0, 300.0)
			_texte(acteur, t("texte.ui.phase") + " %d" % e.phase, Color(1, 0.4, 0.4))
			await _attendre(300)
		"cible_au_hasard":
			_texte(acteur, t("texte.ui.acouphene"), Color(0.9, 0.9, 0.5))
		"boss_vaincu":
			await _attendre(float(rt.get("arret_ms", 400)))
			for u in c.ennemis:
				if vis.has(u):
					for k in 3:
						Vfx.jouer(self, "cible", [Color(1, 0.9, 0.3), Color(1, 0.4, 0.1), Color(0.5, 0.5, 0.5)][k],
								vis[u].position, vis[u].position + Vector2(randf_range(-8, 8), -randf_range(0, 16)), [], 20, 60, 0.6)
			await _attendre(float(rt.get("duree_ms", 1500)) * 0.5)
		"combat_victoire":
			Jeu.etat.billets += int(e.billets)
			_info.text = "+%d %s%s" % [e.billets, t("texte.ui.billets"), _comparaison(Jeu.etat.billets)]
			Audio.evenement("billets_gagnes")
			for u in c.heros:
				if vis.has(u) and not u.est_ko():
					vis[u].jouer(Visuel.pose("combat_victoire"))
			await _attendre(float(rt.get("duree_ms", 1000)))
		"tour_heros":
			Audio.evenement("tour_heros")
		"fin_tour":
			if acteur and _auras.has(acteur) and acteur.preparation.is_empty() and acteur.charge.is_empty():
				_aura(acteur, false)


func _action(e: Dictionary, acteur: Unite) -> void:
	if acteur == null or not vis.has(acteur) or e.type in [Commande.PASSER, Commande.PREPARER, Commande.CHARGER]:
		return
	var v: Visuel = vis[acteur]
	var cibles: Array = e.get("cibles", [])
	if e.type == Commande.COMPETENCE and e.action != r.balance("regles.action_attaque"):
		_texte(acteur, Interface.nom(e.action), Color(1, 1, 1))
	var vers: Vector2 = vis[cibles[0]].position if not cibles.is_empty() and vis.has(cibles[0]) else v.position
	var depart := v.position
	v.orienter(vers - depart)
	if e.action == r.balance("regles.action_attaque"):
		v.jouer(Visuel.pose("combat_attaque"))
	else:
		v.jouer(r.obtenir(e.action).get("pose", Visuel.pose("combat_tech")))
	var tw := create_tween()
	tw.tween_property(v, "position", depart + (vers - depart).normalized() * 10.0 + Vector2(0, -4), 0.08 / Options.vitesse_combat)
	tw.tween_property(v, "position", depart, 0.08 / Options.vitesse_combat)
	await _attendre(float(_retour("attaque_debut").get("duree_ms", 150)))
	if e.type == Commande.COMPETENCE:
		_vfx(acteur, e.action, cibles)
	v.jouer(Visuel.pose("combat_repos"))


func _vfx(acteur: Unite, action: String, cibles: Array) -> void:
	var d := r.obtenir(action)
	var points := cibles.filter(func(x): return vis.has(x)).map(func(x): return vis[x].position + Vector2(0, -vis[x].taille / 2))
	if points.is_empty():
		return
	if d.get("vfx", "") != "" and ResourceLoader.exists("res://" + d.vfx):
		for p in points:
			var n: Node2D = load("res://" + d.vfx).instantiate()
			n.position = p
			add_child(n)
		return
	var element := ""
	for ef in d.get("effets", []):
		if ef.type == "degats":
			element = acteur.type_actuel if ef.element in acteur.modes else ef.element
	var couleur := _couleur_element(element) if element != "" else Color(0.5, 1.0, 0.6)
	var forme: String = d.get("zone", "cible")
	if d.get("ciblage", "") in ["tous_ennemis", "tous_allies"]:
		forme = "tous"
	Vfx.jouer(self, forme, couleur, vis[acteur].position + Vector2(0, -8), points[0], points,
			float(r.balance("zones.rayon_cercle")), float(r.balance("zones.angle_cone_deg")), 0.35 / Options.vitesse_combat)


func _couleur_element(element: String) -> Color:
	if r.contient(element):
		return Color.html(r.obtenir(element).get("couleur_rgb", "#ffffff"))
	return Color.WHITE


func _chiffre(u: Unite, texte: String, couleur: Color, echelle := 1.0) -> void:
	if u == null or not vis.has(u):
		return
	var l := Label.new()
	l.text = texte
	l.modulate = couleur
	l.scale = Vector2.ONE * echelle
	l.position = vis[u].position + Vector2(-6, -vis[u].taille - 14)
	l.z_index = 60
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 10, 0.3)
	tw.tween_interval(float(_retour("degats_infliges").get("chiffre_ms", 600)) / 1000.0 - 0.3)
	tw.tween_property(l, "modulate:a", 0.0, 0.15)
	tw.tween_callback(l.queue_free)


func _texte(u: Unite, texte: String, couleur: Color) -> void:
	if u == null or not vis.has(u):
		return
	var l := Label.new()
	l.text = texte
	l.modulate = couleur
	l.scale = Vector2.ONE
	l.position = vis[u].position + Vector2(-10, -vis[u].taille - 24)
	l.z_index = 60
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 6, 0.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)


func _secouer(u: Unite, force: float, ms: float) -> void:
	if u == null or not vis.has(u):
		return
	var v: Visuel = vis[u]
	var base := v.position
	var tw := create_tween()
	var n := maxi(2, int(ms / 30.0))
	for i in n:
		var f := force * (1.0 - float(i) / n)
		tw.tween_property(v, "position", base + Vector2(randf_range(-f, f), randf_range(-f, f)), 0.03)
	tw.tween_property(v, "position", base, 0.02)


func _flash(u: Unite) -> void:
	if u == null or not vis.has(u):
		return
	var v: Visuel = vis[u]
	v.modulate = Color(3, 3, 3)
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(v) and not u.est_ko():
		v.modulate = Color.WHITE


## Changement de type (modes de Violette) : une seule planche, donc particules et lumière de la couleur du type.
func _changement_type(u: Unite, couleur: Color, rt: Dictionary) -> void:
	var v: Visuel = vis[u]
	var s := float(rt.get("duree_ms", 400)) / 1000.0
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = int(rt.get("particules", 16))
	p.lifetime = s
	p.explosiveness = 1.0
	p.position = Vector2(0, -v.taille / 2)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = v.largeur / 2
	p.direction = Vector2.UP
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 40.0
	p.color = couleur
	v.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	var tw := create_tween()
	tw.tween_property(v, "modulate", Color(couleur.r * 2, couleur.g * 2, couleur.b * 2), s / 4)
	tw.tween_property(v, "modulate", Color.WHITE, s * 3 / 4)


func _flash_ecran() -> void:
	var f := ColorRect.new()
	f.color = Color(1, 1, 1, 0.6)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "color:a", 0.0, 0.2)
	tw.tween_callback(f.queue_free)


func _camera(force: float, ms: float) -> void:
	if Jeu.carte == null or Jeu.carte.joueur == null:
		return
	var cam: Camera2D = Jeu.carte.joueur.camera
	var tw := create_tween()
	for i in int(ms / 30.0):
		tw.tween_property(cam, "offset", Vector2(randf_range(-force, force), randf_range(-force, force)), 0.03)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.03)


func _ko(u: Unite) -> void:
	if u == null or not vis.has(u):
		return
	var v: Visuel = vis[u]
	_aura(u, false)
	v.jouer(Visuel.pose("combat_ko"))
	var tw := create_tween()
	for i in 3:
		tw.tween_property(v, "modulate:a", 0.2, 0.05)
		tw.tween_property(v, "modulate:a", 1.0, 0.05)
	tw.tween_property(v, "modulate:a", 0.0, 0.15)


func _montrer_ko(u: Unite) -> void:
	if u == null or not vis.has(u):
		return
	_aura(u, false)
	vis[u].jouer(Visuel.pose("combat_ko"))
	vis[u].rotation = deg_to_rad(90)
	vis[u].modulate = Color(0.5, 0.5, 0.5)


func _aura(u: Unite, active: bool) -> void:
	if u == null or not vis.has(u):
		return
	if _auras.has(u):
		_auras[u].kill()
		_auras.erase(u)
		vis[u].modulate = Color.WHITE
	if active:
		var tw := create_tween().set_loops()
		tw.tween_property(vis[u], "modulate", Color(1.6, 0.8, 0.6), 0.3)
		tw.tween_property(vis[u], "modulate", Color.WHITE, 0.3)
		_auras[u] = tw


## Le total de billets comparé à un objet réel absurde (feedback.json, regles.comparaisons_billets).
func _comparaison(total: int) -> String:
	var meilleure := ""
	var prix := -1
	for cmp in regles().get("comparaisons_billets", []):
		if int(cmp.billets) <= total and int(cmp.billets) > prix:
			prix = int(cmp.billets)
			meilleure = cmp.texte
	return "   (%s)" % t(meilleure) if meilleure != "" else ""


func _fin() -> void:
	await _attendre(float(regles().get("fin_combat_vers_carte_max_ms", 500)))


# --- Répliques de combat (dialogues/<perso>.json : normal, progrès, sain)

var _dernier := {}


func _repliques(e: Dictionary) -> void:
	if e.evenement == "secret_progres":
		_dire_replique(e.perso, "progres", _dernier)
		return
	_dernier = e
	for u in c.heros:
		var etat_perso := "sain" if u.id in Jeu.etat.persos_sains else "normal"
		_dire_replique(u.id, etat_perso, e)


func _dire_replique(perso: String, etat_perso: String, e: Dictionary) -> void:
	var u: Unite = null
	for h in c.heros:
		if h.id == perso:
			u = h
	if u == null or u.est_ko():
		return
	for rep in r.dialogues(perso).get("repliques", []):
		if rep.etat != etat_perso or not rep.has("declencheur"):
			continue
		var cle_rep: String = "replique:" + rep.id
		if rep.get("une_fois", false) and Jeu.etat.occurrences.has(cle_rep):
			continue
		if not Declencheurs.correspond_sans_compte(rep.declencheur, e):
			continue
		if randf() * 100.0 >= float(rep.get("chance", 100)):
			continue
		Jeu.etat.occurrences[cle_rep] = 1
		_texte(u, t(rep.texte), Color(1, 1, 0.85))
		return


func _centre(unites: Array) -> Vector2:
	var somme := Vector2.ZERO
	for u in unites:
		somme += u.position
	return somme / maxf(1.0, unites.size())
