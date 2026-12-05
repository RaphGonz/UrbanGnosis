class_name IA
extends RefCounted
## IA ennemie : comportements pondérés avec conditions, lus dans les données (Strategy).
## Gère aussi les attaques annoncées un tour avant et les attaques chargées.
## choisir_heros : IA simple pour le simulateur, le combat auto et le debug.


static func choisir(c: Combat, u: Unite) -> Commande:
	if not u.preparation.is_empty():
		var p := u.preparation
		u.preparation = {}
		return Commande.creer(u, Commande.COMPETENCE, p.action, _encore_valides(c, u, p.action, p.cibles))
	if not u.charge.is_empty():
		u.charge.tours -= 1
		if u.charge.tours > 0:
			c.bus.emettre("charge_tour", {acteur = u, tours = u.charge.tours})
			return Commande.creer(u, Commande.PASSER)
		var ch := u.charge
		u.charge = {}
		if ch.equipe_a_agi:
			return Commande.creer(u, Commande.COMPETENCE, ch.action, _encore_valides(c, u, ch.action, ch.cibles))
		c.bus.emettre("charge_annulee", {acteur = u, action = ch.action})
		return Commande.creer(u, Commande.PASSER)
	var candidats := []
	var poids := []
	for comp in u.ia:
		if comp.has("phase") and int(comp.phase) != u.phase:
			continue
		if c.raison_refus(u, comp.action) != "":
			continue
		var cibles := _cibles(c, u, comp)
		if cibles.is_empty() and not _sans_cible(c, comp.action):
			continue
		if not _conditions(c, u, comp.get("si", {}), cibles):
			continue
		candidats.append([comp, cibles])
		poids.append(float(comp.poids))
	if candidats.is_empty():
		return Commande.creer(u, Commande.PASSER)
	var choix: Array = candidats[c.alea.pondere(poids)]
	var comp: Dictionary = choix[0]
	if comp.get("preparee", false):
		return Commande.creer(u, Commande.PREPARER, comp.action, choix[1])
	if comp.get("charge", false):
		return Commande.creer(u, Commande.CHARGER, comp.action, choix[1])
	return Commande.creer(u, Commande.COMPETENCE, comp.action, choix[1])


static func _sans_cible(c: Combat, action: String) -> bool:
	return c.r.obtenir(action).get("ciblage", "ennemi") in ["soi", "tous_allies", "tous_ennemis", "aleatoire"]


static func _encore_valides(c: Combat, u: Unite, action: String, cibles: Array) -> Array:
	var valides := cibles.filter(func(x): return not x.est_ko())
	if valides.is_empty():
		var possibles := c.cibles_possibles(u, action)
		if not possibles.is_empty():
			valides = [c.alea.choisir(possibles)]
	return valides


static func _cibles(c: Combat, u: Unite, comp: Dictionary) -> Array:
	var possibles := c.cibles_possibles(u, comp.action)
	if possibles.is_empty():
		return []
	match comp.get("cible", "heros_aleatoire"):
		"soi": return [u]
		"heros_pv_min", "allie_pv_min":
			var tri := possibles.duplicate()
			tri.sort_custom(func(a, b): return float(a.pv) / a.pv_max() < float(b.pv) / b.pv_max())
			return [tri[0]]
		"heros_pv_max":
			var tri := possibles.duplicate()
			tri.sort_custom(func(a, b): return a.pv > b.pv)
			return [tri[0]]
	return [c.alea.choisir(possibles)]


static func _conditions(c: Combat, u: Unite, si: Dictionary, cibles: Array) -> bool:
	var ratio := 100.0 * u.pv / maxf(u.pv_max(), 1.0)
	if si.has("pv_inf") and not ratio < float(si.pv_inf):
		return false
	if si.has("pv_sup_egal") and not ratio >= float(si.pv_sup_egal):
		return false
	if si.has("tous_les_n_tours") and (u.tours_joues + 1) % int(si.tous_les_n_tours) != 0:
		return false
	if si.has("soi_sans_statut") and u.a_statut(si.soi_sans_statut):
		return false
	if si.has("cible_sans_statut") and cibles.any(func(x): return x.a_statut(si.cible_sans_statut)):
		return false
	return true


## Héros automatique : la tech utilisable qui fait le plus de dégâts estimés, sur l'ennemi le plus faible.
## Soigne un allié sous 35 % de PV si une tech de soin est utilisable.
static func choisir_heros(c: Combat, u: Unite) -> Commande:
	var ennemis := c.vivants(c.ennemis)
	if ennemis.is_empty():
		return Commande.creer(u, Commande.PASSER)
	ennemis.sort_custom(func(a, b): return a.pv < b.pv)
	var blesses := c.vivants(c.heros).filter(func(x): return float(x.pv) / x.pv_max() < 0.35)
	var meilleure := ""
	var score := -1.0
	for t in u.techs:
		if c.raison_refus(u, t) != "":
			continue
		var d := c.r.obtenir(t)
		var s := 0.0
		for e in d.effets:
			if e.type == "degats":
				s += float(e.get("puissance", c.puissance(t))) * u.stat(e.stat)
			elif e.type == "soin" and not blesses.is_empty():
				s += 1000.0
		if d.get("ciblage", "ennemi") == "tous_ennemis" or d.get("zone", "cible") != "cible":
			s *= ennemis.size() * float(c.r.balance("zones.multi_par_cible"))
		if s > score:
			score = s
			meilleure = t
	if meilleure == "":
		return Commande.creer(u, Commande.PASSER)
	var possibles := c.cibles_possibles(u, meilleure)
	var cible: Unite = ennemis[0] if ennemis[0] in possibles else (blesses[0] if not blesses.is_empty() and blesses[0] in possibles else c.alea.choisir(possibles))
	return Commande.creer(u, Commande.COMPETENCE, meilleure, [cible] if cible else [],
			c.partenaires(u, meilleure))


## Type de départ (règle choisir_type_debut) : celui qui bat le plus d'ennemis vivants.
static func choisir_type(c: Combat, u: Unite) -> String:
	var types := c.types_a_choisir(u)
	var meilleur: String = types[0]
	var score_max := -1
	for t in types:
		var bat: Array = c.r.obtenir(t).get("bat", [])
		var score := c.vivants(c.ennemis).filter(func(e): return e.type_actuel in bat).size()
		if score > score_max:
			meilleur = t
			score_max = score
	return meilleur
