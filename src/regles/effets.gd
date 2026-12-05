class_name Effets
extends RefCounted
## Résolveur d'effets : applique une liste de primitives (GDD §13, liste fermée).
## Les règles (bloquer_*, cible_aleatoire, ignorer_regles_combat, immunite) sont lues par le combat.

var c: Combat


func _init(combat: Combat) -> void:
	c = combat


## ctx : {tags, zone, puissance, cumul, objet}
func appliquer(effets: Array, source: Unite, cible: Unite, ctx := {}) -> void:
	for e in effets:
		var vise: Unite = source if e.get("sur", "cible") == "soi" else cible
		if vise == null:
			continue
		match e.type:
			"degats": _degats(e, source, vise, ctx)
			"soin": _soin(e, source, vise)
			"appliquer_statut": appliquer_statut(e.statut, source, vise, e.get("chance", 100.0), e.get("duree_tours", -1))
			"retirer_statut": retirer_statut(e.statut, source, vise)
			"modifier_stat": _modifier_stat(e, vise)
			"ressource": _ressource(e, source, vise, ctx)
			"changer_type": changer_type(vise, e.element)
			"invoquer": c.ajouter_unite(Fabrique.ennemi(c.r, e.ennemi, c.options.get("mondes_finis", 0), c.heros.size()))
			"declencher": vise.declencheurs.append(e)


# --- Primitives

func _degats(e: Dictionary, source: Unite, cible: Unite, ctx: Dictionary) -> void:
	if cible.est_ko():
		return
	var r := c.r
	var element := _element(e.element, source)
	var multi_el := Formules.multi_element(r, element, cible.type_actuel)
	var multi := multi_el
	if ctx.get("zone", "cible") != "cible":
		multi *= float(r.balance("zones.multi_par_cible"))
	var bonus := 0.0
	if r.balance("regles.tags.contact") in ctx.get("tags", []):
		bonus += source.stat(source.s("degats_contact"))
	if element == source.type_choisi:
		bonus += source.stat(source.s("degats_type_choisi"))
	multi *= 1.0 + bonus / 100.0
	if cible.camp == "heros":
		multi *= float(c.options.get("multi_degats_recus_heros", 1.0))
	var critique := c.alea.chance(float(r.balance("degats.critique_chance")) * 100.0)
	var variance := c.alea.reel(r.balance("degats.variance_min"), r.balance("degats.variance_max"))
	var puissance: float = e.get("puissance", ctx.get("puissance", 1.0))
	var montant := Formules.degats(r, puissance, source.stat(e.stat), cible.stat(cible.s("defense")),
			multi, variance, critique)
	cible.pv = maxi(0, cible.pv - montant)
	var neutre: float = r.balance("elements.multi_neutre")
	c.bus.emettre("degats_infliges", {acteur = source, cible = cible, perso = cible.id, montant = montant,
			element = element, critique = critique, multi_element = multi_el,
			pv = cible.pv, pv_max = cible.pv_max(), tags = ctx.get("tags", [])})
	if critique:
		c.bus.emettre("critique", {acteur = source, cible = cible})
	if multi_el > neutre:
		source.jauge += float(r.balance("elements.bonus_jauge_faiblesse"))
		c.bus.emettre("faiblesse_touchee", {acteur = source, cible = cible, element = element})
	elif multi_el < neutre:
		c.bus.emettre("resistance", {acteur = source, cible = cible, element = element})
	if c.r.contient(cible.element) and c.r.obtenir(cible.element).get("prend_type_attaque_recue", false):
		changer_type(cible, element)
	if cible.pv == 0:
		c.mettre_ko(cible, source, ctx)
	else:
		c.verifier_phase(cible)


func _soin(e: Dictionary, source: Unite, cible: Unite) -> void:
	if cible.est_ko():
		return
	var stat: String = e.get("stat", source.s("magie"))
	var montant := Formules.soin(e.get("puissance", 1.0), source.stat(stat), cible.stat(cible.s("soins_recus")))
	_ajouter_pv(cible, montant, source)


func appliquer_statut(statut: String, source: Unite, cible: Unite, chance := 100.0, duree := -1) -> bool:
	var d := c.r.obtenir(statut)
	if not c.alea.chance(chance):
		return false
	var tours: int = duree if duree >= 0 else int(d.duree_tours)
	if source and d.has("bonus_duree_stat"):
		tours += int(source.stat(d.bonus_duree_stat))
	if d.get("portee", "unite") == "combat":
		return _poser(c.terrain, statut, d, tours, source, cible)
	if cible.est_ko() and statut != c.r.balance("regles.statut_ko"):
		return false
	if _immunise(cible, statut, d):
		c.bus.emettre("statut_refuse", {cible = cible, perso = cible.id, statut = statut})
		return false
	return _poser(cible.statuts, statut, d, tours, source, cible)


func _poser(liste: Array, statut: String, d: Dictionary, tours: int, source: Unite, cible: Unite) -> bool:
	for st in liste:
		if st.id != statut:
			continue
		match d.cumul:
			"ignorer":
				return false
			"cumuler":
				st.cumul = mini(st.cumul + 1, int(d.cumul_max))
				st.tours = tours
			"remplacer_si_plus_fort":
				if tours <= st.tours:
					return false
				st.tours = tours
			_:
				st.tours = tours
		c.bus.emettre("statut_applique", {acteur = source, cible = cible, perso = cible.id, statut = statut})
		return true
	liste.append({id = statut, tours = tours, cumul = 1, source = source})
	c.bus.emettre("statut_applique", {acteur = source, cible = cible, perso = cible.id, statut = statut})
	return true


func _immunise(cible: Unite, statut: String, d: Dictionary) -> bool:
	if cible.immunites_tours.get(statut, 0) > 0:
		return true
	for e in cible.regles("immunite"):
		if statut in e.get("statuts", []):
			return true
		if e.get("premier_statut_negatif_par_combat", false) and d.get("negatif", false) \
				and not cible.drapeaux.get("premier_negatif_refuse", false):
			cible.drapeaux["premier_negatif_refuse"] = true
			return true
	return false


func retirer_statut(statut: String, source: Unite, cible: Unite) -> void:
	var avant := cible.statuts.size()
	cible.statuts = cible.statuts.filter(func(st): return st.id != statut)
	if cible.statuts.size() == avant:
		return
	c.bus.emettre("statut_retire", {cible = cible, perso = cible.id, statut = statut})
	if statut == c.r.balance("regles.statut_ko"):
		c.bus.emettre("reanimation_recue", {acteur = source, cible = cible, perso = cible.id})


func _modifier_stat(e: Dictionary, cible: Unite) -> void:
	cible.mods_combat.append({stat = e.stat, mode = e.mode, valeur = e.valeur, tours = int(e.get("duree_tours", -1))})


func _ressource(e: Dictionary, source: Unite, cible: Unite, ctx: Dictionary) -> void:
	if e.get("auto_degats", false):
		for im in cible.regles("immunite"):
			if im.get("auto_degats", false):
				return
	var n: int = ctx.get("cumul", 1) if e.get("par_cumul", false) else 1
	var maxi := {pv = cible.pv_max(), pt = cible.pt_max(), jauge_atb = c.r.balance("atb.jauge_max"), billets = 0}
	var montant: float = e.get("valeur", 0.0)
	if e.has("pourcent_max"):
		montant = float(maxi[e.ressource]) * e.pourcent_max / 100.0
	montant *= n
	match e.ressource:
		"pv":
			if montant >= 0:
				_ajouter_pv(cible, roundi(montant), source)
			elif not cible.est_ko():
				cible.pv = maxi(0, cible.pv + roundi(montant))
				c.bus.emettre("pv_perdus", {cible = cible, perso = cible.id, montant = -roundi(montant), pv = cible.pv, pv_max = cible.pv_max()})
				if cible.pv == 0:
					c.mettre_ko(cible, source, ctx)
		"pt":
			cible.pt = clampi(cible.pt + roundi(montant), 0, cible.pt_max())
		"jauge_atb":
			cible.jauge = clampf(cible.jauge + montant, 0.0, maxi.jauge_atb)
		"billets":
			c.billets_bonus += roundi(montant)


func _ajouter_pv(cible: Unite, montant: int, source: Unite) -> void:
	if cible.est_ko() or montant <= 0:
		return
	cible.pv = mini(cible.pv_max(), cible.pv + montant)
	var donnees := {acteur = source, cible = cible, montant = montant, pv = cible.pv, pv_max = cible.pv_max()}
	if source:
		c.bus.emettre("soin_lance", donnees.merged({perso = source.id}))
	c.bus.emettre("soin_recu", donnees.merged({perso = cible.id, par_equipier = source != null and source != cible}))


func changer_type(cible: Unite, element: String) -> void:
	if element == "" or element == cible.type_actuel or not cible.regles("bloquer_changement_type").is_empty():
		return
	var ancien := cible.type_actuel
	cible.type_actuel = element
	c.bus.emettre("type_change", {cible = cible, perso = cible.id, ancien = ancien, nouveau = element})


## Un élément de tech qui est un des modes du lanceur suit son mode actuel (ex. Violette).
func _element(element: String, source: Unite) -> String:
	if element in source.modes:
		return source.type_actuel
	return element
