class_name Secrets
extends RefCounted
## Compteurs des secrets (liste fermée, GDD §6.2) et évaluation des conditions.
## Les compteurs vivent dans l'état de partie (EtatPartie.compteurs) pour être sauvegardés.
##
## Compteurs : techs_lancees_element(perso, element), analyses, soins_lances(perso), soins_recus(perso),
## ko_subis(perso), reanimations_recues(perso), changements_type(perso), dernier_coup_boss,
## dernier_coup_boss_tag, actions_pendant_charge, cables_debranches, chemins_faciles_pris,
## pieces, persos_sains (lus dans l'état).

var r: Registre
var valeurs: Dictionary   ## "nom|perso|element" → valeur
var etat_lecture: Callable ## (nom) → valeur pour pieces et persos_sains
var secret := {}           ## secret du chapitre en cours (pour la progression)
var bus: Bus


func _init(registre: Registre, p_valeurs: Dictionary, p_etat_lecture := Callable()) -> void:
	r = registre
	valeurs = p_valeurs
	etat_lecture = p_etat_lecture


static func cle(nom: String, perso := "", element := "") -> String:
	return "%s|%s|%s" % [nom, perso, element]


func lire(nom: String, perso := "", element := "") -> Variant:
	if nom in ["pieces", "persos_sains"] and etat_lecture.is_valid():
		return etat_lecture.call(nom)
	return valeurs.get(cle(nom, perso, element), 0)


func ajouter(nom: String, perso := "", element := "", n := 1) -> void:
	var k := cle(nom, perso, element)
	valeurs[k] = int(valeurs.get(k, 0)) + n


func definir(nom: String, valeur: Variant) -> void:
	valeurs[cle(nom)] = valeur


## Écoute le bus. Priorité haute : les compteurs sont à jour avant les répliques de progrès.
func ecouter(p_bus: Bus) -> void:
	bus = p_bus
	bus.ecouter(_sur_evenement, 100)


func _sur_evenement(e: Dictionary) -> void:
	var avant := _ecart_egalite()
	match e.evenement:
		"tech_lancee":
			ajouter("techs_lancees_element", e.perso, e.element)
			if r.balance("regles.tags.analyse") in e.get("tags", []):
				ajouter("analyses")
		"soin_lance": ajouter("soins_lances", e.perso)
		"soin_recu":
			if e.get("par_equipier", false):
				ajouter("soins_recus", e.perso)
		"ko_subi": ajouter("ko_subis", e.perso)
		"reanimation_recue": ajouter("reanimations_recues", e.perso)
		"type_change": ajouter("changements_type", e.perso)
		"ennemi_ko":
			if e.get("boss", false):
				definir("dernier_coup_boss", e.source_perso)
				var contact: String = r.balance("regles.tags.contact")
				definir("dernier_coup_boss_tag", contact if contact in e.get("tags", []) else "")
		"action_pendant_charge": ajouter("actions_pendant_charge")
		"cable_debranche": ajouter("cables_debranches")
		"chemin_facile_pris": ajouter("chemins_faciles_pris")
	_progres(e, avant)


## Réplique de progrès : l'événement correspond à une entrée 'progres' du secret en cours.
func _progres(e: Dictionary, ecart_avant: float) -> void:
	if secret.is_empty() or bus == null:
		return
	for p in secret.get("progres", []):
		if not Declencheurs.correspond(p, e):
			continue
		if p.get("quand", "") == "rapproche_egalite" and not _ecart_egalite() < ecart_avant:
			continue
		bus.emettre("secret_progres", {perso = secret.perso})
		return


## Écart entre les deux côtés de la première condition à deux compteurs (pour « rapproche_egalite »).
func _ecart_egalite() -> float:
	for c in secret.get("conditions", []):
		if c.has("compteur_b"):
			return absf(float(_valeur_a(c)) - float(_valeur_b(c)))
	return 0.0


func _valeur_a(c: Dictionary) -> Variant:
	return lire(c.compteur, c.get("perso", ""), c.get("element", ""))


func _valeur_b(c: Dictionary) -> Variant:
	if c.has("compteur_b"):
		return lire(c.compteur_b, c.get("perso_b", c.get("perso", "")), c.get("element_b", c.get("element", "")))
	return c.get("valeur")


## Toutes les conditions vraies. totaux_carte : compteur → total sur la carte (egal_total_carte).
func evaluer(conditions: Array, totaux_carte := {}) -> bool:
	for c in conditions:
		var a: Variant = _valeur_a(c)
		var b: Variant = _valeur_b(c)
		match c.operateur:
			"egal":
				if not _egal(a, b): return false
			"inf":
				if not float(a) < float(b): return false
			"sup_egal":
				if not float(a) >= float(b): return false
			"entre":
				if not (float(a) >= float(b[0]) and float(a) <= float(b[1])): return false
			"egal_total_carte":
				if not (totaux_carte.has(c.compteur) and float(a) == float(totaux_carte[c.compteur])): return false
	return true


static func _egal(a: Variant, b: Variant) -> bool:
	if (a is float or a is int) and (b is float or b is int):
		return float(a) == float(b)
	return str(a) == str(b)
