class_name Fabrique
extends RefCounted
## Construit les Unites d'un combat à partir des définitions et de l'état de partie.


## Héros. etat : {pv, pt, mondes_finis, sain, techs}. pv/pt absents = pleins.
static func heros(r: Registre, perso: String, etat := {}) -> Unite:
	var d := r.obtenir(perso)
	var u := _unite(r, perso, "heros")
	var mondes: int = etat.get("mondes_finis", 0)
	for st in d.stats_monde_0:
		u.base[st] = _croit(r, st, d.stats_monde_0[st], mondes, true)
	u.element = d.element
	u.type_actuel = d.element
	u.modes = d.get("modes", []).duplicate()
	u.techs = etat.get("techs", d.get("techs", [])).duplicate()
	if etat.get("sain", false) and d.has("passif_sain"):
		for e in d.passif_sain.effets:
			if e.type == "declencher":
				u.declencheurs.append(e)
			else:
				u.passifs.append(e)
	u.pv = clampi(etat.get("pv", u.pv_max()), 0, u.pv_max())
	u.pt = clampi(etat.get("pt", u.pt_max()), 0, u.pt_max())
	if u.pv == 0:
		u.statuts.append({id = r.balance("regles.statut_ko"), tours = 0, cumul = 1, source = null})
	return u


## Ennemi. Stats propres si l'ennemi en a, sinon celles de son archétype (PV des boss selon l'équipe).
static func ennemi(r: Registre, id: String, mondes_finis := 0, nb_heros := 3) -> Unite:
	var d := r.obtenir(id)
	var arch := r.obtenir(d.archetype)
	var u := _unite(r, id, "ennemis")
	var stats: Dictionary = d.get("stats", arch.stats_monde_0)
	for st in stats:
		u.base[st] = _croit(r, st, stats[st], mondes_finis, false)
	u.boss = d.has("phases")  # un boss déclare ses phases
	u.phases = maxi(1, int(d.get("phases", 1)))
	var pv_cle := u.s("pv_max")
	if u.boss and not d.has("stats"):
		u.base[pv_cle] = Formules.pv_boss(r, u.base[pv_cle], nb_heros)
	u.element = d.element if d.element != null else r.balance("regles.element_neutre")
	u.type_actuel = u.element
	u.ia = d.ia
	u.billets = int(arch.get("billets", 0))
	u.pv = u.pv_max()
	u.pt = u.pt_max() if u.base.has(u.s("pt_max")) else 999
	return u


static func _unite(r: Registre, id: String, camp: String) -> Unite:
	var u := Unite.new()
	u.r = r
	u.id = id
	u.camp = camp
	return u


static func _croit(r: Registre, stat: String, valeur: float, mondes: int, equipe: bool) -> int:
	if r.contient(stat) and not r.obtenir(stat).get("croit_avec_mondes", true):
		return roundi(valeur)
	return Formules.croissance(r, valeur, mondes, equipe)
