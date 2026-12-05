class_name Formules
extends RefCounted
## Toutes les formules du jeu (GDD §4). Les constantes viennent de balance.json.


## Dégâts : puissance × stat × k / (k + défense) × multiplicateurs × aléa × critique, minimum degats_min.
static func degats(r: Registre, puissance: float, stat: float, defense: float,
		multi: float, variance: float, critique: bool) -> int:
	var k: float = r.balance("degats.k_defense")
	var v := puissance * stat * k / (k + maxf(defense, 0.0)) * multi * variance
	if critique:
		v *= float(r.balance("degats.critique_multi"))
	return maxi(int(r.balance("degats.degats_min")), roundi(v))


## Multiplicateur d'élément : « bat » ×1,5, même type ×0,5, sinon ×1,0. L'élément neutre ne bat rien.
static func multi_element(r: Registre, attaque: String, type_cible: String) -> float:
	if attaque == "" or type_cible == "" or attaque == r.balance("regles.element_neutre"):
		return r.balance("elements.multi_neutre")
	if attaque == type_cible:
		return r.balance("elements.multi_meme_type")
	if r.contient(attaque) and type_cible in r.obtenir(attaque).get("bat", []):
		return r.balance("elements.multi_avantage")
	return r.balance("elements.multi_neutre")


## Soin : puissance × magie × (1 + bonus %), sans défense.
static func soin(puissance: float, magie: float, bonus_pourcent: float) -> int:
	return maxi(0, roundi(puissance * magie * (1.0 + bonus_pourcent / 100.0)))


static func jauge_depart(r: Registre, vitesse: float, alea: Alea) -> float:
	return vitesse * float(r.balance("atb.depart_par_vitesse")) \
			+ alea.reel(0.0, float(r.balance("atb.depart_aleatoire_max")))


static func gain_jauge(r: Registre, vitesse: float, dt: float) -> float:
	return vitesse * float(r.balance("atb.gain_par_vitesse_par_seconde")) * dt


## Croissance par mondes finis (la vitesse ne croît pas : voir stats.json).
static func croissance(r: Registre, base: float, mondes_finis: int, equipe: bool) -> int:
	var taux: float = r.balance("croissance.equipe_par_monde" if equipe else "croissance.ennemis_par_monde")
	return roundi(base * (1.0 + taux * mondes_finis))


## PV d'un boss selon la taille de l'équipe : pv × (héros ÷ équipe complète).
static func pv_boss(r: Registre, pv: float, nb_heros: int) -> int:
	return roundi(pv * nb_heros / float(r.balance("equipe.a_partir_chapitre_2")))


## Phase d'un boss à N phases : la phase k commence sous 1 - (k-1)/N des PV max.
static func phase(ratio_pv: float, phases: int) -> int:
	for k in range(phases, 1, -1):
		if ratio_pv <= 1.0 - float(k - 1) / phases:
			return k
	return 1


## Pipeline unique : base → + plats → × (1 + Σ %) → × multiplicateurs → bornes → arrondi.
static func modificateurs(base: float, mods: Array, mini: float, maxi: float, arrondir: bool) -> float:
	var plat := 0.0
	var pct := 0.0
	var multi := 1.0
	for m in mods:
		match m.mode:
			"plat": plat += m.valeur
			"pourcent": pct += m.valeur
			"multi": multi *= m.valeur
	var v := clampf((base + plat) * (1.0 + pct / 100.0) * multi, mini, maxi)
	return roundf(v) if arrondir else v


## Arrêt sur image (feedback.json, regles.hitstop_ms).
static func arret_image_ms(regles: Dictionary, degats_subis: float, pv_max: float, critique: bool) -> int:
	var h: Dictionary = regles.hitstop_ms
	var ms := float(h.base) + float(h.par_ratio_degats) * degats_subis / maxf(pv_max, 1.0)
	ms = clampf(ms, h.min, h.max)
	if critique:
		ms += float(h.bonus_critique)
	return roundi(ms)
