extends Node
## Autoload : menus du jeu. Pause partout (menu), debug (F1, versions de développement seulement).

var _ouvert := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func t(id: String) -> String:
	return Interface.t(id)


func r() -> Registre:
	return Donnees.registre


func _unhandled_input(ev: InputEvent) -> void:
	if _ouvert or Interface.occupe or Jeu.etat == null:
		return
	if ev.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		pause()
	elif ev.is_action_pressed("debug") and OS.is_debug_build():
		get_viewport().set_input_as_handled()
		debug()


# --- Pause

func pause() -> void:
	_ouvert = true
	get_tree().paused = true
	var i := 0
	while true:
		var entrees := [{texte = t("texte.ui.reprendre")}, {texte = t("texte.ui.equipe")},
				{texte = t("texte.ui.objets")}, {texte = t("texte.ui.bestiaire")}, {texte = t("texte.ui.options")},
				{texte = t("texte.ui.sauvegarder"), actif = Jeu.etat.chapitre == "" and not Jeu.en_combat},
				{texte = t("texte.ui.quitter_titre")}]
		i = await Interface.choisir(t("texte.ui.pause") + "   %d %s" % [Jeu.etat.billets, t("texte.ui.billets")], entrees, i)
		match i:
			1: await equipe()
			2: await objets()
			3: await bestiaire()
			4: await options()
			5:
				Jeu.sauvegarder()
				break
			6:
				if await Interface.oui_non(t("texte.ui.confirmer_quitter")):
					_ouvert = false
					Jeu.retour_titre()
					return
			_: break
	get_tree().paused = false
	_ouvert = false


func equipe() -> void:
	var e: EtatPartie = Jeu.etat
	var lignes := []
	for p in e.equipe:
		var u := Progression.unite_heros(r(), e, p)
		var sain := t("texte.ui.sain") if p in e.persos_sains else ""
		lignes.append({texte = "%s %s" % [Interface.nom(p), sain],
				droite = "PV %d/%d  PT %d/%d" % [u.pv, u.pv_max(), u.pt, u.pt_max()]})
	var i := await Interface.choisir(t("texte.ui.equipe"), lignes)
	if i < 0:
		return
	var p: String = e.equipe[i]
	var u := Progression.unite_heros(r(), e, p)
	var details := []
	for st in u.base:
		details.append({texte = Interface.nom(st), droite = str(int(u.stat(st)))})
	for tech in u.techs:
		details.append({texte = Interface.nom(tech), droite = "%d PT" % _cout(tech)})
	await Interface.choisir(Interface.nom(p), details)


func _cout(tech: String) -> int:
	var d := r().obtenir(tech)
	if d.has("cout"):
		return int(d.cout.pt)
	for rg in r().balance("rangs_techs"):
		if int(rg.rang) == int(d.get("rang", 0)):
			return int(rg.cout_pt)
	return 0


## Objets hors combat : soins et réveils sur l'équipe.
func objets() -> void:
	var e: EtatPartie = Jeu.etat
	while true:
		var ids := e.inventaire.keys().filter(func(o): return e.inventaire[o] > 0)
		var lignes := ids.map(func(o): return {texte = Interface.nom(o), droite = "x%d" % e.inventaire[o]})
		var i := await Interface.choisir(t("texte.ui.objets"), lignes)
		if i < 0:
			return
		var objet: String = ids[i]
		var j := await Interface.choisir(Interface.nom(objet), e.equipe.map(func(p): return {texte = Interface.nom(p)}))
		if j < 0:
			continue
		var heros := e.equipe.map(func(p): return Progression.unite_heros(r(), e, p))
		var c := Combat.new(r(), Alea.new(), Bus.new(), heros, [], {inventaire = e.inventaire})
		c.executer(Commande.creer(heros[j], Commande.OBJET, objet, [heros[j]]))
		for u in heros:
			e.pv[u.id] = u.pv
			e.pt[u.id] = u.pt
		c.liberer()


func bestiaire() -> void:
	var lignes := []
	for id in Jeu.etat.bestiaire:
		var d := r().obtenir(id)
		var faible := "?"
		if Jeu.etat.bestiaire[id].get("faiblesse_connue", false) and d.get("faiblesse") != null:
			faible = Interface.nom(d.faiblesse)
		lignes.append({texte = Interface.nom(id), droite = t("texte.ui.faible_a") + " " + faible})
	await Interface.choisir(t("texte.ui.bestiaire"), lignes)


# --- Options

func options() -> void:
	var i := 0
	while true:
		var o := Options
		var entrees := [
			{texte = t("texte.ui.volume_musique"), droite = "%d %%" % roundi(o.volume_musique * 100)},
			{texte = t("texte.ui.volume_sons"), droite = "%d %%" % roundi(o.volume_sons * 100)},
			{texte = t("texte.ui.vitesse_combat"), droite = "x%d" % o.vitesse_combat},
			{texte = t("texte.ui.mode_atb"), droite = t("texte.ui.attente") if o.mode_attente else t("texte.ui.actif")},
			{texte = t("texte.ui.plein_ecran"), droite = t("texte.ui.oui") if o.plein_ecran else t("texte.ui.non")},
			{texte = t("texte.ui.touches")}]
		i = await Interface.choisir(t("texte.ui.options"), entrees, i)
		match i:
			0: o.volume_musique = wrapf(o.volume_musique + 0.1, 0.0, 1.05)
			1: o.volume_sons = wrapf(o.volume_sons + 0.1, 0.0, 1.05)
			2: o.vitesse_combat = 2 if o.vitesse_combat == 1 else 1
			3: o.mode_attente = not o.mode_attente
			4: o.plein_ecran = not o.plein_ecran
			5: await touches()
			_: break
		o.sauver()


func touches() -> void:
	var actions := ["haut", "bas", "gauche", "droite", "valider", "annuler", "menu", "vitesse"]
	while true:
		var i := await Interface.choisir(t("texte.ui.touches"),
				actions.map(func(a): return {texte = t("texte.ui.action_" + a), droite = Controles.nom_touche(a)}))
		if i < 0:
			return
		Interface.notifier(t("texte.ui.appuyer_touche"), 3.0)
		var touche: int = await _touche()
		if touche != 0:
			Controles.changer_touche(actions[i], touche)


signal _touche_lue(code: int)
var _attend_touche := false


func _touche() -> int:
	_attend_touche = true
	return await _touche_lue


func _input(ev: InputEvent) -> void:
	if _attend_touche and ev is InputEventKey and ev.pressed:
		_attend_touche = false
		get_viewport().set_input_as_handled()
		_touche_lue.emit(ev.physical_keycode)


# --- Distributeur

func distributeur() -> void:
	var e: EtatPartie = Jeu.etat
	var boutique: Variant = r().obtenir(e.chapitre).get("boutique") if e.chapitre != "" else null
	if boutique == null:
		return
	var stock: Array = boutique.stock
	var i := 0
	while true:
		var lignes := stock.map(func(o): return {texte = Interface.nom(o),
				droite = "%d  (x%d)" % [int(r().obtenir(o).prix), int(e.inventaire.get(o, 0))]})
		i = await Interface.choisir(t("texte.ui.distributeur") + "   %d %s" % [e.billets, t("texte.ui.billets")], lignes, i)
		if i < 0:
			return
		var refus := Economie.acheter(r(), e, stock[i])
		if refus != "":
			Audio.evenement("action_refusee")
			Interface.notifier(t("texte.ui.achat_" + refus))
		else:
			Audio.evenement("billets_gagnes")


# --- Hub

## Parler à un partenaire, le prendre ou le laisser pour le prochain chapitre.
func partenaire(perso: String) -> void:
	var dans := perso in Jeu.partenaires_choisis
	var i := await Interface.choisir(Interface.nom(perso), [{texte = t("texte.ui.discuter")},
			{texte = t("texte.ui.laisser") if dans else t("texte.ui.recruter")}])
	match i:
		0:
			await Interface.dire([{qui = perso, texte = _replique_hub(perso)}])
		1:
			if dans:
				Jeu.partenaires_choisis.erase(perso)
				Interface.notifier(Interface.nom(perso) + " " + t("texte.ui.reste_au_hub"))
			else:
				Jeu.partenaires_choisis.append(perso)
				Interface.notifier(Interface.nom(perso) + " " + t("texte.ui.vient_avec_toi"))


## Réplique de hub : dialogues/<perso>.json, déclencheur {evenement: "hub"}, état normal ou sain.
func _replique_hub(perso: String) -> String:
	var d := r().dialogues(perso)
	var etat_perso := "sain" if perso in Jeu.etat.persos_sains else "normal"
	var choix := []
	for rep in d.get("repliques", []):
		if rep.get("declencheur", {}).get("evenement") == "hub" and rep.etat == etat_perso:
			choix.append(rep.texte)
	return choix.pick_random() if not choix.is_empty() else "texte.ui.rien_a_dire"


## Choisir le prochain chapitre. Il faut le bon nombre de partenaires.
func carrefour() -> void:
	var e: EtatPartie = Jeu.etat
	var dispo := Progression.chapitres_disponibles(r(), e, OS.is_debug_build())
	var lignes := dispo.map(func(c): return {texte = t(r().obtenir(c).lieu),
			droite = "%d/%d" % [Jeu.partenaires_choisis.size(), Progression.partenaires_a_choisir(r(), e, c)]})
	var i := await Interface.choisir(t("texte.ui.carrefour"), lignes)
	if i < 0:
		return
	var chapitre: String = dispo[i]
	var attendu := Progression.partenaires_a_choisir(r(), e, chapitre)
	if Jeu.partenaires_choisis.size() != attendu:
		await Interface.dire([{qui = "", texte = "texte.ui.partenaires_manquants"}])
		Interface.notifier("%s : %d" % [t("texte.ui.partenaires_attendus"), attendu], 3.0)
		return
	Jeu.commencer_chapitre(chapitre)


# --- Debug

func debug() -> void:
	_ouvert = true
	get_tree().paused = true
	var e: EtatPartie = Jeu.etat
	var entrees := [{texte = "Aller à un chapitre"}, {texte = "Finir 1 chapitre (pièce)"}, {texte = "Rendre un perso sain"},
			{texte = "Gagner le combat en cours", actif = Jeu.en_combat}, {texte = "+100 billets"},
			{texte = "Recruter tout le monde"}, {texte = "Voir la fin"},
			{texte = "Combat auto : " + ("oui" if Jeu.combat_auto else "non")}]
	var i := await Interface.choisir("DEBUG", entrees)
	get_tree().paused = false
	_ouvert = false
	match i:
		0:
			var ch := Array(r().ids("chapitre"))
			var j := await Interface.choisir("Chapitre", ch.map(func(c): return {texte = c}))
			if j >= 0:
				Jeu.partenaires_choisis = Progression.partenaires_possibles(r(), e).slice(0,
						Progression.partenaires_a_choisir(r(), e, ch[j]))
				Jeu.commencer_chapitre(ch[j])
		1: Jeu.debug_finir_chapitres(1)
		2:
			var p := Array(r().ids("perso"))
			var j := await Interface.choisir("Perso", p.map(func(x): return {texte = x}))
			if j >= 0 and not p[j] in e.persos_sains:
				e.persos_sains.append(p[j])
		3:
			if Jeu.vue_combat:
				Jeu.vue_combat.gagner()
		4: e.billets += 100
		5:
			for p in r().ids("perso"):
				if not p in e.recrues:
					e.recrues.append(p)
			if Jeu.carte:
				get_tree().reload_current_scene()
		6: Jeu.jouer_fin()
		7: Jeu.combat_auto = not Jeu.combat_auto
