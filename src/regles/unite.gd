class_name Unite
extends RefCounted
## Un combattant pendant un combat : état seulement. Sa définition reste dans le registre.

var r: Registre
var id := ""              ## perso.* ou ennemi.*
var camp := ""            ## "heros" ou "ennemis"
var base := {}            ## stat.* → valeur après croissance
var pv := 0
var pt := 0
var jauge := 0.0
var element := ""         ## type d'origine
var type_actuel := ""
var type_choisi := ""     ## type au début du combat
var modes: Array = []     ## types possibles (changer de mode)
var techs: Array = []     ## competence.*
var statuts: Array = []   ## {id, tours, cumul, source}
var passifs: Array = []   ## effets de passifs actifs
var declencheurs: Array = [] ## effets 'declencher' actifs
var mods_combat: Array = []  ## {stat, mode, valeur, tours} posés par des techs (-1 = tout le combat)
var immunites_tours := {} ## statut → tours d'immunité restants
var drapeaux := {}        ## états à usage unique dans le combat
var terrain: Array = []   ## statuts de portée combat (partagés par toutes les unités)
var position := Vector2.ZERO
var billets := 0
var boss := false
var phases := 1
var phase := 1
var ia: Array = []
var preparation := {}     ## action annoncée, jouée au tour suivant
var charge := {}          ## {action, cibles, tours, equipe_a_agi}
var tours_joues := 0


func s(cle: String) -> String:
	return r.balance("regles.stats." + cle)


func pv_max() -> int:
	return int(stat(s("pv_max")))


func pt_max() -> int:
	return int(stat(s("pt_max")))


func est_ko() -> bool:
	return a_statut(r.balance("regles.statut_ko"))


func a_statut(statut: String) -> bool:
	for st in statuts:
		if st.id == statut:
			return true
	return false


## Tous les effets actifs sur l'unité : statuts, arrêtés du terrain (sauf s'ils sont ignorés), passifs.
## Chaque entrée : {effet, cumul}.
func effets_actifs() -> Array:
	var sortie := []
	for st in statuts:
		for e in r.obtenir(st.id).effets:
			sortie.append({effet = e, cumul = st.cumul})
	if not _ignore_terrain():
		for st in terrain:
			for e in r.obtenir(st.id).effets:
				sortie.append({effet = e, cumul = st.cumul})
	for e in passifs:
		sortie.append({effet = e, cumul = 1})
	return sortie


## Règles actives d'un type (ex. "bloquer_action").
func regles(type: String) -> Array:
	var sortie := []
	for a in effets_actifs():
		if a.effet.type == type:
			sortie.append(a.effet)
	return sortie


func _ignore_terrain() -> bool:
	for e in passifs:
		if e.type == "ignorer_regles_combat":
			return true
	return false


## Valeur finale d'une stat (pipeline unique de Formules.modificateurs).
func stat(id_stat: String) -> float:
	var mods := []
	for a in effets_actifs():
		var e: Dictionary = a.effet
		if e.type == "modifier_stat" and e.stat == id_stat:
			var n: int = a.cumul if e.get("par_cumul", false) else 1
			if e.mode == "multi":
				mods.append({mode = "multi", valeur = pow(e.valeur, n)})
			else:
				mods.append({mode = e.mode, valeur = e.valeur * n})
	for m in mods_combat:
		if m.stat == id_stat:
			mods.append(m)
	var def: Dictionary = r.obtenir(id_stat) if r.contient(id_stat) else {}
	var mini: float = def.get("min", -INF)
	var maxi: float = def.get("max", INF)
	return Formules.modificateurs(base.get(id_stat, def.get("base", 0.0)), mods, mini, maxi,
			def.get("type", "") == "entier")


func stats_affichees() -> Dictionary:
	var sortie := {}
	for k in base:
		sortie[k] = stat(k)
	return sortie
