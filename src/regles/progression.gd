class_name Progression
extends RefCounted
## Progression : mondes finis, techs débloquées, chapitres ouverts, équipe, secrets, fins.


static func mondes_finis(r: Registre, etat: EtatPartie) -> int:
	return etat.chapitres_finis.filter(func(c): return r.obtenir(c).groupe in ["fixe", "libre"]).size()


static func prologue_fini(r: Registre, etat: EtatPartie) -> bool:
	return etat.chapitres_finis.any(func(c): return r.obtenir(c).groupe == "prologue")


static func protagoniste(r: Registre) -> String:
	return r.balance("regles.protagoniste")


## Rang de tech le plus haut débloqué pour toute l'équipe (balance.json, rangs_techs.obtenu).
static func rang_debloque(r: Registre, etat: EtatPartie) -> int:
	var mondes := mondes_finis(r, etat)
	var rang := 0
	for rg in r.balance("rangs_techs"):
		var o: String = rg.obtenu
		var ok := o == "debut_prologue" \
				or (o == "fin_prologue" and prologue_fini(r, etat)) \
				or (o.begins_with("mondes_finis_") and mondes >= int(o.trim_prefix("mondes_finis_")))
		if ok:
			rang = maxi(rang, int(rg.rang))
	return rang


## Techs d'un perso : ses techs de base, ses simples débloquées, ses doubles et triples débloquées.
static func techs(r: Registre, etat: EtatPartie, perso: String) -> Array:
	var sortie: Array = r.obtenir(perso).get("techs", []).duplicate()
	var rang := rang_debloque(r, etat)
	var triples := mondes_finis(r, etat) >= int(r.balance("deblocages.triples_mondes_finis"))
	var en_test: bool = etat.chapitre != "" and r.obtenir(etat.chapitre).groupe == "test"
	for id in r.ids("competence"):
		var d := r.obtenir(id)
		if not perso in d.get("persos", []) or int(d.get("rang", 0)) > rang or d.get("statut", "") == "a_concevoir":
			continue
		if d.get("categorie", "simple") == "triple" and not triples:
			continue
		if r.balance("regles.tags.test") in d.get("tags", []) and not en_test:
			continue  # les techs de test ne servent qu'aux chapitres de test
		if not id in sortie:
			sortie.append(id)
	return sortie


static func unite_heros(r: Registre, etat: EtatPartie, perso: String) -> Unite:
	var e := {mondes_finis = mondes_finis(r, etat), sain = perso in etat.persos_sains, techs = techs(r, etat, perso)}
	if etat.pv.has(perso):
		e.pv = etat.pv[perso]
	if etat.pt.has(perso):
		e.pt = etat.pt[perso]
	return Fabrique.heros(r, perso, e)


## Chapitres ouverts au hub : prologue, puis les fixes dans l'ordre, puis les libres ;
## la finale à N mondes finis.
static func chapitres_disponibles(r: Registre, etat: EtatPartie, avec_tests := false) -> Array:
	var sortie := []
	var chapitres := Array(r.ids("chapitre"))
	var par_groupe := func(g): return chapitres.filter(func(c): return r.obtenir(c).groupe == g and not c in etat.chapitres_finis)
	if not prologue_fini(r, etat):
		sortie = par_groupe.call("prologue")
	else:
		var fixes: Array = par_groupe.call("fixe")
		fixes.sort_custom(func(a, b): return int(r.obtenir(a).ordre) < int(r.obtenir(b).ordre))
		if not fixes.is_empty():
			sortie = [fixes[0]]
		else:
			sortie = par_groupe.call("libre")
		if mondes_finis(r, etat) >= int(r.balance("deblocages.hotel_de_ville_mondes_finis")):
			sortie += par_groupe.call("finale")
	if avec_tests:
		sortie += chapitres.filter(func(c): return r.obtenir(c).groupe == "test")
	return sortie


static func taille_equipe(r: Registre, chapitre: String) -> int:
	var d := r.obtenir(chapitre)
	match d.groupe:
		"prologue": return int(r.balance("equipe.prologue"))
		"finale": return int(r.balance("equipe.finale"))
	if int(d.get("ordre", 0) if d.get("ordre") != null else 0) == 1:
		return int(r.balance("equipe.chapitre_1"))
	return int(r.balance("equipe.a_partir_chapitre_2"))


## Partenaires à choisir au hub : taille - protagoniste - la recrue du chapitre si elle est nouvelle.
static func partenaires_a_choisir(r: Registre, etat: EtatPartie, chapitre: String) -> int:
	var recrue: Variant = r.obtenir(chapitre).get("recrue")
	var nouvelle: bool = recrue != null and recrue != protagoniste(r) and not recrue in etat.recrues
	return maxi(0, mini(taille_equipe(r, chapitre) - 1 - (1 if nouvelle else 0), partenaires_possibles(r, etat).size()))


static func partenaires_possibles(r: Registre, etat: EtatPartie) -> Array:
	return etat.recrues.filter(func(p): return p != protagoniste(r))


static func nouvelle_partie(r: Registre) -> EtatPartie:
	var e := EtatPartie.new()
	e.recrues = [protagoniste(r)]
	return e


## Départ du hub vers un chapitre : équipe, soin complet, compteurs du secret remis à zéro.
static func commencer_chapitre(r: Registre, etat: EtatPartie, chapitre: String, partenaires: Array) -> void:
	etat.chapitre = chapitre
	etat.equipe = [protagoniste(r)] + partenaires
	etat.compteurs = {}
	etat.objets_pris = etat.objets_pris.filter(func(k): return not k.begins_with(chapitre + ":"))
	soigner_equipe(r, etat)
	var secret: Variant = r.obtenir(chapitre).get("secret")
	if secret is Dictionary and secret.moment_verification == "debut_finale":
		_verifier_secret(r, etat, secret, {})


static func soigner_equipe(r: Registre, etat: EtatPartie) -> void:
	for p in etat.equipe:
		etat.pv.erase(p)
		etat.pt.erase(p)


## La recrue du chapitre rejoint l'équipe en cours de route.
static func recruter(r: Registre, etat: EtatPartie, perso: String) -> void:
	if not perso in etat.recrues:
		etat.recrues.append(perso)
	if not perso in etat.equipe:
		etat.equipe.append(perso)


## Boss vaincu : secret vérifié, chapitre fini, recrue gardée. Renvoie {secret_reussi, nouvelles_techs}.
static func finir_chapitre(r: Registre, etat: EtatPartie, totaux_carte := {}) -> Dictionary:
	var chapitre := etat.chapitre
	var d := r.obtenir(chapitre)
	var avant := {}
	for p in etat.recrues:
		avant[p] = techs(r, etat, p)
	var reussi := false
	var secret: Variant = d.get("secret")
	if secret is Dictionary and secret.moment_verification in ["fin_boss", "fin_chapitre"]:
		reussi = _verifier_secret(r, etat, secret, totaux_carte)
	if d.get("recrue") != null:
		recruter(r, etat, d.recrue)
	if not chapitre in etat.chapitres_finis:
		etat.chapitres_finis.append(chapitre)
	var nouvelles := []
	for p in etat.recrues:
		for t in techs(r, etat, p):
			if not t in avant.get(p, []) and not t in nouvelles:
				nouvelles.append(t)
	etat.chapitre = ""
	etat.compteurs = {}
	return {secret_reussi = reussi, nouvelles_techs = nouvelles}


static func _verifier_secret(r: Registre, etat: EtatPartie, secret: Dictionary, totaux: Dictionary) -> bool:
	if not secrets(r, etat).evaluer(secret.conditions, totaux):
		return false
	if not secret.perso in etat.persos_sains:
		etat.persos_sains.append(secret.perso)
	return true


static func secrets(r: Registre, etat: EtatPartie) -> Secrets:
	var s := Secrets.new(r, etat.compteurs, func(nom):
		match nom:
			"pieces": return mondes_finis(r, etat)
			"persos_sains": return etat.persos_sains.filter(func(p): return p != protagoniste(r)).size()
		return 0)
	if etat.chapitre != "" and r.obtenir(etat.chapitre).get("secret") is Dictionary:
		s.secret = r.obtenir(etat.chapitre).secret
	return s


## Première fin dont les conditions sont vraies.
static func fin(r: Registre, etat: EtatPartie) -> String:
	var s := secrets(r, etat)
	for f in r.ids("fin"):
		if s.evaluer(r.obtenir(f).conditions):
			return f
	return ""
