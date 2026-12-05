class_name Combat
extends RefCounted
## Résolveur de combat ATB (GDD §2.4). Pur : reçoit des Commandes, émet des événements sur le bus.
## États : en_cours → victoire | defaite | fuite.
## options : mode_attente, multi_degats_recus_heros, mondes_finis, fuite_possible, inventaire (objet → qté)

const EN_COURS := "en_cours"
const VICTOIRE := "victoire"
const DEFAITE := "defaite"
const FUITE := "fuite"

var r: Registre
var alea: Alea
var bus: Bus
var options := {}
var heros: Array = []
var ennemis: Array = []
var terrain: Array = []      ## statuts de portée combat (arrêtés)
var etat := EN_COURS
var file_prets: Array = []   ## héros dont la jauge est pleine, en attente d'une Commande
var menu_ouvert := false     ## mode attente : les jauges s'arrêtent
var duree_s := 0.0
var billets_bonus := 0
var effets: Effets


func _init(registre: Registre, p_alea: Alea, p_bus: Bus, p_heros: Array, p_ennemis: Array, p_options := {}) -> void:
	r = registre
	alea = p_alea
	bus = p_bus
	options = p_options
	effets = Effets.new(self)
	for u in p_heros:
		ajouter_unite(u)
	for u in p_ennemis:
		ajouter_unite(u)


func ajouter_unite(u: Unite) -> void:
	(heros if u.camp == "heros" else ennemis).append(u)
	u.terrain = terrain
	u.jauge = Formules.jauge_depart(r, u.stat(u.s("vitesse")), alea)
	u.type_choisi = u.type_actuel
	if u.position == Vector2.ZERO:
		var liste: Array = heros if u.camp == "heros" else ennemis
		u.position = Vector2(-1 if u.camp == "heros" else 1, 0) * 100.0 \
				+ Vector2(0, (liste.size() - 1) * float(r.balance("zones.rayon_cercle")))
	if etat == EN_COURS and duree_s > 0.0:
		bus.emettre("unite_ajoutee", {cible = u})


func demarrer() -> void:
	bus.ecouter(_sur_evenement, -100)
	bus.emettre("combat_debut", {heros = heros, ennemis = ennemis})


## Casse les références circulaires (bus, résolveur, sources des statuts) à la fin du combat.
func liberer() -> void:
	bus.retirer(_sur_evenement)
	effets = null
	terrain.clear()
	for u in heros + ennemis:
		u.statuts.clear()
		u.terrain = []
		u.preparation = {}
		u.charge = {}


func vivants(camp: Array) -> Array:
	return camp.filter(func(u): return not u.est_ko())


func allies(u: Unite) -> Array:
	return heros if u.camp == "heros" else ennemis


func adversaires(u: Unite) -> Array:
	return ennemis if u.camp == "heros" else heros


func est_combat_de_boss() -> bool:
	return ennemis.any(func(u): return u.boss)


# --- 1. Les jauges avancent

func avancer(dt: float) -> void:
	if etat != EN_COURS:
		return
	if options.get("mode_attente", false) and menu_ouvert and not file_prets.is_empty():
		return
	duree_s += dt
	var jauge_max: float = r.balance("atb.jauge_max")
	for u in heros + ennemis:
		if etat != EN_COURS:
			return
		if u.est_ko() or u in file_prets:
			continue
		u.jauge += Formules.gain_jauge(r, u.stat(u.s("vitesse")), dt)
		if u.jauge >= jauge_max:
			u.jauge = jauge_max
			_tour_pret(u)


## Avance jusqu'à ce qu'un héros attende une Commande ou que le combat finisse.
func avancer_jusqu_au_choix(pas := 0.05, limite_s := 600.0) -> void:
	var debut := duree_s
	while etat == EN_COURS and file_prets.is_empty() and duree_s - debut < limite_s:
		avancer(pas)


# --- 2–4. Début du tour

func _tour_pret(u: Unite) -> void:
	_statuts_moment(u, "debut_tour")
	if etat != EN_COURS:
		return
	if u.est_ko() or not u.regles("bloquer_action").is_empty():
		bus.emettre("tour_passe", {acteur = u, perso = u.id})
		_fin_tour(u)
		return
	if u.camp == "ennemis":
		executer(IA.choisir(self, u))
	else:
		file_prets.append(u)
		bus.emettre("tour_heros", {acteur = u, perso = u.id})


func _statuts_moment(u: Unite, moment: String) -> void:
	for st in u.statuts.duplicate():
		var d := r.obtenir(st.id)
		if d.moment == moment:
			effets.appliquer(d.effets.filter(func(e): return e.type == "ressource"), st.source, u,
					{cumul = st.cumul})


# --- Ce que le joueur peut faire

## Actions possibles pour un héros : [{type, action, utilisable, raison}]
func actions_possibles(u: Unite) -> Array:
	var sortie := []
	for t in u.techs:
		var raison := raison_refus(u, t)
		sortie.append({type = Commande.COMPETENCE, action = t, utilisable = raison == "", raison = raison})
	for o in options.get("inventaire", {}):
		if options.inventaire[o] > 0:
			sortie.append({type = Commande.OBJET, action = o, utilisable = true, raison = ""})
	for m in u.modes:
		if m != u.type_actuel:
			var bloque := not u.regles("bloquer_changement_type").is_empty()
			sortie.append({type = Commande.CHANGER_MODE, action = m, utilisable = not bloque, raison = "bloque" if bloque else ""})
	sortie.append({type = Commande.PASSER, action = "", utilisable = true, raison = ""})
	return sortie


## Règle choisir_type_debut : types proposés au début du combat (ordre de elements.json) ; [] sinon.
func types_a_choisir(u: Unite) -> Array:
	var regle := u.regles("choisir_type_debut")
	if regle.is_empty() or u.est_ko():
		return []
	if regle[0].has("types"):
		return regle[0].types.duplicate()
	var neutre: String = r.balance("regles.element_neutre")
	return r.table("elements.json").elements.map(func(e): return e.id).filter(func(id): return id != neutre)


## Fixe le type au début du combat (passe outre bloquer_changement_type, qui sert ensuite à le garder).
func choisir_type(u: Unite, element: String) -> void:
	var ancien := u.type_actuel
	u.type_actuel = element
	u.type_choisi = element
	if ancien != element:
		bus.emettre("type_change", {cible = u, perso = u.id, ancien = ancien, nouveau = element})


## "" si la tech est utilisable ; sinon "pt", "bloque" ou "partenaires".
func raison_refus(u: Unite, competence: String) -> String:
	var d := r.obtenir(competence)
	for p in [u] + partenaires(u, competence):
		if p == null:
			return "partenaires"
		if p.base.has(p.s("pt_max")) and p.pt < cout(competence):
			return "pt"
	var tags := tags_de(d)
	for e in u.regles("bloquer_tags"):
		for t in e.get("tags", []):
			if t in tags:
				return "bloque"
	return ""


## Autres héros nécessaires à une double ou triple (null si l'un manque ou n'est pas prêt).
func partenaires(u: Unite, competence: String) -> Array:
	var d := r.obtenir(competence)
	var sortie := []
	for p in d.get("persos", []):
		if p == u.id:
			continue
		var trouve: Unite = null
		for h in file_prets:
			if h.id == p and not h.est_ko():
				trouve = h
		sortie.append(trouve)
	if d.get("categorie", "simple") in ["simple", "ennemi"]:
		return []
	return sortie


func cout(competence: String) -> int:
	var d := r.obtenir(competence)
	if d.has("cout"):
		return int(d.cout.pt)
	return int(_rang(d).get("cout_pt", 0))


func puissance(competence: String) -> float:
	return float(_rang(r.obtenir(competence)).get("puissance", 1.0))


func _rang(d: Dictionary) -> Dictionary:
	for rg in r.balance("rangs_techs"):
		if int(rg.rang) == int(d.get("rang", 0)):
			return rg
	return {}


## Tags d'une tech : ses tags, sa catégorie et les éléments de ses dégâts.
func tags_de(d: Dictionary) -> Array:
	var tags: Array = d.get("tags", []).duplicate()
	tags.append(d.get("categorie", ""))
	for e in d.get("effets", []):
		if e.type == "degats":
			tags.append(e.element)
	return tags


## Cibles possibles d'une tech ou d'un objet selon son ciblage.
func cibles_possibles(u: Unite, action: String) -> Array:
	match r.obtenir(action).get("ciblage", "ennemi"):
		"soi": return [u]
		"allie", "tous_allies": return vivants(allies(u))
		"allie_ko": return allies(u).filter(func(x): return x.est_ko())
		_: return vivants(adversaires(u))


## Unités touchées : ciblage « tous_* » ou zone (cercle, ligne, cône, tous) autour de la cible.
func zone(u: Unite, action: String, principale: Unite) -> Array:
	var d := r.obtenir(action)
	match d.get("ciblage", "ennemi"):
		"soi": return [u]
		"tous_allies": return vivants(allies(u))
		"tous_ennemis": return vivants(adversaires(u))
		"aleatoire":
			var v := vivants(adversaires(u))
			return [alea.choisir(v)] if not v.is_empty() else []
	if principale == null:
		return []
	var camp: Array = allies(principale)
	var candidats: Array = camp.filter(func(x): return x.est_ko() == principale.est_ko())
	match d.get("zone", "cible"):
		"tous":
			return candidats
		"cercle":
			var rayon: float = r.balance("zones.rayon_cercle")
			return candidats.filter(func(x): return x.position.distance_to(principale.position) <= rayon)
		"ligne":
			var largeur: float = r.balance("zones.largeur_ligne")
			var dir := (principale.position - u.position).normalized()
			return candidats.filter(func(x):
				var v: Vector2 = x.position - u.position
				return v.dot(dir) > 0.0 and absf(v.cross(dir)) <= largeur / 2.0)
		"cone":
			var demi := deg_to_rad(float(r.balance("zones.angle_cone_deg")) / 2.0)
			var axe := principale.position - u.position
			return candidats.filter(func(x): return absf(axe.angle_to(x.position - u.position)) <= demi + 0.0001)
	return [principale]


# --- 5–6. Exécution d'une Commande

func executer(cmd: Commande) -> void:
	if etat != EN_COURS:
		return
	var u := cmd.acteur
	var acteurs := [u] + cmd.participants
	for a in acteurs:
		file_prets.erase(a)
		a.jauge = 0.0
	_suivre_charge(cmd)
	match cmd.type:
		Commande.COMPETENCE: _competence(cmd)
		Commande.OBJET: _objet(cmd)
		Commande.CHANGER_MODE:
			bus.emettre("action_debut", {acteur = u, type = cmd.type, action = cmd.action, cibles = [u]})
			effets.changer_type(u, cmd.action)
		Commande.PASSER:
			bus.emettre("action_debut", {acteur = u, type = cmd.type, action = "", cibles = []})
		Commande.PREPARER:
			u.preparation = {action = cmd.action, cibles = cmd.cibles}
			bus.emettre("attaque_preparee", {acteur = u, action = cmd.action, cibles = cmd.cibles})
		Commande.CHARGER:
			var tours := int(r.obtenir(u.id).get("attaque_chargee", {}).get("tours_charge", 1))
			u.charge = {action = cmd.action, cibles = cmd.cibles, tours = tours, equipe_a_agi = false}
			bus.emettre("charge_debut", {acteur = u, action = cmd.action, tours = tours})
	for a in acteurs:
		_fin_tour(a)


func _competence(cmd: Commande) -> void:
	var u := cmd.acteur
	var d := r.obtenir(cmd.action)
	for a in [u] + cmd.participants:
		if a.base.has(a.s("pt_max")):
			a.pt = maxi(0, a.pt - cout(cmd.action))
	var principale: Unite = cmd.cibles[0] if not cmd.cibles.is_empty() else null
	principale = _acouphene(u, principale)
	var touchees := zone(u, cmd.action, principale)
	var tags := tags_de(d)
	bus.emettre("action_debut", {acteur = u, type = cmd.type, action = cmd.action, cibles = touchees,
			participants = cmd.participants, zone = d.get("zone", "cible")})
	var element := _element_principal(d, u)
	for a in [u] + cmd.participants:
		bus.emettre("tech_lancee", {acteur = a, perso = a.id, competence = cmd.action, element = element, tags = tags})
	if r.balance("regles.tags.contact") in tags:
		bus.emettre("attaque_contact", {acteur = u, perso = u.id})
	var ctx := {tags = tags, zone = d.get("zone", "cible") if touchees.size() > 1 else "cible",
			puissance = d.get("puissance", puissance(cmd.action)), competence = cmd.action}
	for cible in touchees:
		if etat != EN_COURS:
			return
		effets.appliquer(d.effets, u, cible, ctx)
	bus.emettre("action_fin", {acteur = u, action = cmd.action})


func _objet(cmd: Commande) -> void:
	var inv: Dictionary = options.get("inventaire", {})
	if inv.get(cmd.action, 0) <= 0:
		return
	inv[cmd.action] -= 1
	var d := r.obtenir(cmd.action)
	var cibles := zone(cmd.acteur, cmd.action, cmd.cibles[0] if not cmd.cibles.is_empty() else null)
	bus.emettre("action_debut", {acteur = cmd.acteur, type = cmd.type, action = cmd.action, cibles = cibles})
	bus.emettre("objet_utilise", {acteur = cmd.acteur, perso = cmd.acteur.id, objet = cmd.action})
	for cible in cibles:
		effets.appliquer(d.effets, cmd.acteur, cible, {tags = []})
	bus.emettre("action_fin", {acteur = cmd.acteur, action = cmd.action})


func _element_principal(d: Dictionary, u: Unite) -> String:
	for e in d.get("effets", []):
		if e.type == "degats":
			return u.type_actuel if e.element in u.modes else e.element
	return ""


## Acouphène : la cible peut être tirée au hasard (alliés compris si la règle le dit).
func _acouphene(u: Unite, principale: Unite) -> Unite:
	for e in u.regles("cible_aleatoire"):
		if alea.chance(e.get("chance", 0.0)):
			var pool := vivants(adversaires(u))
			if e.get("inclut_allies", false):
				pool += vivants(allies(u))
			if not pool.is_empty():
				var nouvelle: Unite = alea.choisir(pool)
				bus.emettre("cible_au_hasard", {acteur = u, cible = nouvelle})
				return nouvelle
	return principale


## Charge d'un boss : une action d'un héros pendant la charge la fait partir.
func _suivre_charge(cmd: Commande) -> void:
	if cmd.acteur.camp != "heros":
		return
	for e in ennemis:
		if e.charge.is_empty() or e.est_ko():
			continue
		if cmd.type == Commande.PASSER:
			bus.emettre("tour_passe_pendant_charge", {acteur = cmd.acteur, perso = cmd.acteur.id})
		else:
			e.charge.equipe_a_agi = true
			bus.emettre("action_pendant_charge", {acteur = cmd.acteur, perso = cmd.acteur.id})


# --- 7–9. Fin du tour

func _fin_tour(u: Unite) -> void:
	_statuts_moment(u, "fin_tour")
	for st in u.statuts.duplicate():
		if st.tours <= 0:
			continue  # durée 0 : jusqu'à un réveil ou la fin du combat
		st.tours -= 1
		if st.tours == 0:
			u.statuts.erase(st)
			var apres := int(r.obtenir(st.id).get("immunite_apres_tours", 0))
			if apres > 0:
				u.immunites_tours[st.id] = apres
			bus.emettre("statut_expire", {cible = u, perso = u.id, statut = st.id})
	for k in u.immunites_tours.keys():
		u.immunites_tours[k] -= 1
		if u.immunites_tours[k] <= 0:
			u.immunites_tours.erase(k)
	for m in u.mods_combat.duplicate():
		if m.tours > 0:
			m.tours -= 1
			if m.tours == 0:
				u.mods_combat.erase(m)
	for st in terrain.duplicate():
		if st.source == u and st.tours > 0:
			st.tours -= 1
			if st.tours == 0:
				terrain.erase(st)
				bus.emettre("statut_expire", {cible = null, statut = st.id})
	u.tours_joues += 1
	bus.emettre("fin_tour", {acteur = u, perso = u.id})
	verifier_fin()


func mettre_ko(u: Unite, source: Unite, ctx := {}) -> void:
	u.pv = 0
	u.statuts.clear()
	u.mods_combat.clear()
	u.preparation = {}
	u.charge = {}
	u.jauge = 0.0
	file_prets.erase(u)
	u.statuts.append({id = r.balance("regles.statut_ko"), tours = 0, cumul = 1, source = source})
	var donnees := {acteur = source, cible = u, perso = u.id, boss = u.boss,
			source_perso = source.id if source else "", tags = ctx.get("tags", [])}
	bus.emettre("ko_subi", donnees)
	if u.camp == "ennemis" and u.est_ko():
		bus.emettre("ennemi_ko", donnees.merged({billets = u.billets}))
	elif u.camp == "heros" and u.est_ko():
		bus.emettre("ko_allie", donnees)
	verifier_fin()


func verifier_phase(u: Unite) -> void:
	if not u.boss or u.phases <= 1:
		return
	var p := Formules.phase(float(u.pv) / u.pv_max(), u.phases)
	if p > u.phase:
		u.phase = p
		bus.emettre("phase_change", {acteur = u, phase = p})


func verifier_fin() -> void:
	if etat != EN_COURS:
		return
	if vivants(ennemis).is_empty():
		etat = VICTOIRE
		var billets := billets_bonus
		for e in ennemis:
			billets += e.billets
		if est_combat_de_boss():
			bus.emettre("boss_vaincu", {})
		bus.emettre("combat_victoire", {billets = billets, duree_s = duree_s})
	elif vivants(heros).is_empty():
		etat = DEFAITE
		bus.emettre("defaite", {duree_s = duree_s})


func fuir() -> bool:
	if etat != EN_COURS or est_combat_de_boss() or not options.get("fuite_possible", true):
		return false
	etat = FUITE
	bus.emettre("fuite", {})
	return true


## Déclencheurs ('declencher' des passifs et des techs) : l'événement doit concerner l'unité.
func _sur_evenement(e: Dictionary) -> void:
	if etat != EN_COURS and e.evenement != "ko_subi":
		return
	for u in heros + ennemis:
		if e.get("cible", e.get("acteur")) != u:
			continue
		for d in u.declencheurs:
			if d.evenement != e.evenement:
				continue
			var cle := "declencheur_%d" % u.declencheurs.find(d)
			if d.get("une_fois_par_combat", false):
				if u.drapeaux.get(cle, false):
					continue
				u.drapeaux[cle] = true
			effets.appliquer(d.effets, u, u, {})
