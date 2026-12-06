extends GutTest

var r: Registre


func before_all() -> void:
	r = Registre.new()
	assert_true(r.charger("res://data"), "\n".join(r.erreurs))


func _combat(heros: Array, ennemis: Array, graine := 1, options := {}) -> Combat:
	var hs := []
	for h in heros:
		hs.append(h if h is Unite else Fabrique.heros(r, h))
	var es := []
	for e in ennemis:
		es.append(e if e is Unite else Fabrique.ennemi(r, e, 0, hs.size()))
	var c := Combat.new(r, Alea.new(graine), Bus.new(), hs, es, options)
	c.demarrer()
	return c


func _evenements(c: Combat, nom: String) -> Array:
	return c.bus.journal.filter(func(e): return e.evenement == nom)


# --- Formules

func test_degats_formule() -> void:
	# 1.0 × 12 × 50 / (50 + 10) = 10
	assert_eq(Formules.degats(r, 1.0, 12, 10, 1.0, 1.0, false), 10)
	assert_eq(Formules.degats(r, 1.0, 12, 10, 1.0, 1.0, true), 15)
	assert_eq(Formules.degats(r, 0.0, 12, 10, 1.0, 1.0, false), 1, "minimum")


func test_elements() -> void:
	assert_eq(Formules.multi_element(r, "element.foudre", "element.gaz"), 1.5)
	assert_eq(Formules.multi_element(r, "element.foudre", "element.foudre"), 0.5)
	assert_eq(Formules.multi_element(r, "element.foudre", "element.eau"), 1.0)
	assert_eq(Formules.multi_element(r, "element.neutre", "element.gaz"), 1.0)
	assert_eq(Formules.multi_element(r, "element.gaz", "element.thermique_chaud"), 1.5, "Violette faible au gaz")


func test_pipeline_modificateurs() -> void:
	var mods := [{mode = "plat", valeur = 2}, {mode = "pourcent", valeur = 50}, {mode = "multi", valeur = 0.5}]
	assert_eq(Formules.modificateurs(10, mods, 1, 255, true), 9.0)  # (10+2)×1,5×0,5 = 9
	assert_eq(Formules.modificateurs(10, [{mode = "multi", valeur = 100}], 1, 255, true), 255.0)


func test_phases() -> void:
	assert_eq(Formules.phase(0.6, 2), 1)
	assert_eq(Formules.phase(0.5, 2), 2)
	assert_eq(Formules.phase(0.6, 3), 2)
	assert_eq(Formules.phase(0.3, 3), 3)


func test_croissance_sans_vitesse() -> void:
	var u := Fabrique.heros(r, "perso.red", {mondes_finis = 2})
	assert_eq(u.pv_max(), 180)  # 120 × 1,5
	assert_eq(u.stat("stat.vitesse"), 10.0)


func test_boss_pv_selon_equipe() -> void:
	assert_eq(Fabrique.ennemi(r, "ennemi.test_boss", 0, 3).pv_max(), 440)
	assert_eq(Fabrique.ennemi(r, "ennemi.test_boss", 0, 2).pv_max(), 293)
	assert_eq(Fabrique.ennemi(r, "ennemi.boss_poste_source", 0, 1).pv_max(), 110, "stats propres")


# --- Combat

func test_tour_et_attaque() -> void:
	var c := _combat(["perso.red"], ["ennemi.test_commun"])
	c.avancer_jusqu_au_choix()
	assert_eq(c.file_prets.size(), 1)
	var red: Unite = c.file_prets[0]
	var cible: Unite = c.ennemis[0]
	var avant := cible.pv
	c.executer(Commande.creer(red, Commande.COMPETENCE, "competence.attaque", [cible]))
	assert_lt(cible.pv, avant)
	assert_eq(red.jauge, 0.0)
	assert_eq(_evenements(c, "fin_tour").filter(func(e): return e.acteur == red).size(), 1)


func test_combat_reproductible() -> void:
	var a := _simuler(42)
	var b := _simuler(42)
	assert_eq(a, b)


func _simuler(graine: int) -> Array:
	var c := _combat(["perso.red", "perso.violette"], ["ennemi.test_commun", "ennemi.test_rapide"], graine)
	while c.etat == Combat.EN_COURS:
		c.avancer_jusqu_au_choix()
		if c.etat == Combat.EN_COURS:
			c.executer(IA.choisir_heros(c, c.file_prets[0]))
	return [c.etat, c.duree_s, c.heros[0].pv]


func test_victoire_billets() -> void:
	var c := _combat(["perso.red"], ["ennemi.test_rapide"])
	c.ennemis[0].pv = 1
	c.avancer_jusqu_au_choix()
	c.executer(Commande.creer(c.file_prets[0], Commande.COMPETENCE, "competence.attaque", [c.ennemis[0]]))
	assert_eq(c.etat, Combat.VICTOIRE)
	assert_eq(_evenements(c, "combat_victoire")[0].billets, 4)


func test_faiblesse_donne_de_la_jauge() -> void:
	var red := Fabrique.heros(r, "perso.red", {techs = ["competence.test_red_choc"]})
	var c := _combat([red], ["ennemi.test_lourd"])  # boue : foudre ×1,0
	var gaz := Fabrique.ennemi(r, "ennemi.test_commun")  # travaux : foudre ×1,5
	c.ajouter_unite(gaz)
	c.avancer_jusqu_au_choix()
	c.executer(Commande.creer(red, Commande.COMPETENCE, "competence.test_red_choc", [gaz]))
	assert_eq(_evenements(c, "faiblesse_touchee").size(), 1)
	assert_eq(red.jauge, 25.0)
	assert_eq(red.pt, 27, "coût du rang 1")


func test_pas_assez_de_pt() -> void:
	var red := Fabrique.heros(r, "perso.red", {techs = ["competence.test_red_choc"], pt = 2})
	var c := _combat([red], ["ennemi.test_commun"])
	assert_eq(c.raison_refus(red, "competence.test_red_choc"), "pt")


func test_zone_cercle() -> void:
	var red := Fabrique.heros(r, "perso.red", {techs = ["competence.test_red_arc"]})
	var e1 := Fabrique.ennemi(r, "ennemi.test_commun")
	var e2 := Fabrique.ennemi(r, "ennemi.test_commun")
	var e3 := Fabrique.ennemi(r, "ennemi.test_commun")
	e1.position = Vector2(100, 0)
	e2.position = Vector2(100, 30)
	e3.position = Vector2(100, 200)
	var c := _combat([red], [e1, e2, e3])
	assert_eq(c.zone(red, "competence.test_red_arc", e1).size(), 2)


func test_zone_ligne_et_tous() -> void:
	var v := Fabrique.heros(r, "perso.violette")
	v.position = Vector2(-100, 0)
	var e1 := Fabrique.ennemi(r, "ennemi.test_commun")
	var e2 := Fabrique.ennemi(r, "ennemi.test_commun")
	var e3 := Fabrique.ennemi(r, "ennemi.test_commun")
	e1.position = Vector2(50, 0)
	e2.position = Vector2(150, 5)
	e3.position = Vector2(100, 100)
	var c := _combat([v], [e1, e2, e3])
	assert_eq(c.zone(v, "competence.test_violette_givre", e1).size(), 2)
	assert_eq(c.zone(v, "competence.test_double", e1).size(), 3)


func test_mode_de_violette_change_l_element() -> void:
	var v := Fabrique.heros(r, "perso.violette", {techs = ["competence.test_violette_givre"]})
	var c := _combat([v], ["ennemi.test_lourd"])
	c.avancer_jusqu_au_choix()
	c.executer(Commande.creer(v, Commande.CHANGER_MODE, "element.thermique_chaud"))
	assert_eq(v.type_actuel, "element.thermique_chaud")
	c.avancer_jusqu_au_choix()
	c.executer(Commande.creer(v, Commande.COMPETENCE, "competence.test_violette_givre", [c.ennemis[0]]))
	assert_eq(_evenements(c, "tech_lancee").filter(func(e): return e.acteur == v)[0].element, "element.thermique_chaud")


func test_multimodal_prend_le_type_recu() -> void:
	var rosie := Fabrique.heros(r, "perso.rosie")
	var c := _combat([rosie], ["ennemi.test_rapide"])
	c.effets.appliquer([{type = "degats", stat = "stat.attaque", element = "element.eau", puissance = 0.1}], c.ennemis[0], rosie)
	assert_eq(rosie.type_actuel, "element.eau")
	c.effets.appliquer_statut("statut.ignore", rosie, rosie)
	c.effets.appliquer([{type = "degats", stat = "stat.attaque", element = "element.gaz", puissance = 0.1}], c.ennemis[0], rosie)
	assert_eq(rosie.type_actuel, "element.eau", "Ignoré bloque le changement")


# --- Statuts

func test_statut_cumul_et_stat() -> void:
	var c := _combat(["perso.red"], ["ennemi.test_commun"])
	var red: Unite = c.heros[0]
	for i in 7:
		c.effets.appliquer_statut("statut.embourbe", null, red)
	assert_eq(red.statuts[0].cumul, 5, "max 5")
	assert_eq(red.stat("stat.vitesse"), 5.0, "vitesse −50 %")


func test_paralysie_puis_immunite() -> void:
	var c := _combat(["perso.red"], ["ennemi.test_commun"])
	var red: Unite = c.heros[0]
	c.effets.appliquer_statut("statut.paralyse", null, red)
	red.jauge = 99.9
	c.avancer(0.1)
	assert_eq(c.file_prets.size(), 0, "tour passé")
	assert_false(red.a_statut("statut.paralyse"))
	assert_false(c.effets.appliquer_statut("statut.paralyse", null, red), "immunité 2 tours")


func test_poison_debut_de_tour() -> void:
	var c := _combat(["perso.red"], ["ennemi.test_commun"])
	var red: Unite = c.heros[0]
	c.effets.appliquer_statut("statut.poison", null, red)
	red.jauge = 99.9
	c.avancer(0.1)
	assert_eq(red.pv, 113)  # 120 − 6 % (7,2 → 7)


func test_ko_et_reveil() -> void:
	var c := _combat(["perso.red", "perso.violette"], ["ennemi.test_commun"], 1, {inventaire = {"objet.reveil": 1}})
	var red: Unite = c.heros[0]
	c.mettre_ko(red, null)
	assert_true(red.est_ko())
	var v: Unite = c.heros[1]
	v.jauge = 100.0
	c.file_prets.append(v)
	c.executer(Commande.creer(v, Commande.OBJET, "objet.reveil", [red]))
	assert_false(red.est_ko())
	assert_eq(red.pv, 30)
	assert_eq(_evenements(c, "reanimation_recue").size(), 1)


# --- Passifs sains

func test_passif_blanchard_se_releve() -> void:
	var b := Fabrique.heros(r, "perso.blanchard", {sain = true})
	var c := _combat([b, "perso.red"], ["ennemi.test_commun"])
	c.mettre_ko(b, c.ennemis[0])
	assert_false(b.est_ko())
	assert_eq(b.pv, 1)
	c.mettre_ko(b, c.ennemis[0])
	assert_true(b.est_ko(), "une fois par combat")


func test_passif_brunehilde_refuse_le_premier_negatif() -> void:
	var b := Fabrique.heros(r, "perso.brunehilde", {sain = true})
	var c := _combat([b], ["ennemi.test_commun"])
	assert_false(c.effets.appliquer_statut("statut.poison", null, b))
	assert_true(c.effets.appliquer_statut("statut.poison", null, b))


func test_passif_jaunathan_immunites() -> void:
	var j := Fabrique.heros(r, "perso.jaunathan", {sain = true})
	var c := _combat([j], ["ennemi.test_commun"])
	assert_false(c.effets.appliquer_statut("statut.acouphene", null, j))
	c.effets.appliquer([{type = "ressource", ressource = "pv", pourcent_max = -10, auto_degats = true}], j, j)
	assert_eq(j.pv, j.pv_max())


func test_passif_violette_jauge_au_changement_de_mode() -> void:
	var v := Fabrique.heros(r, "perso.violette", {sain = true})
	var c := _combat([v], ["ennemi.test_commun"])
	c.avancer_jusqu_au_choix()
	c.executer(Commande.creer(v, Commande.CHANGER_MODE, "element.thermique_chaud"))
	assert_eq(v.jauge, 50.0)


func test_passif_olivier_accelere_plus_long() -> void:
	var o := Fabrique.heros(r, "perso.olivier", {sain = true})
	var c := _combat([o], ["ennemi.test_commun"])
	c.effets.appliquer_statut("statut.accelere", o, o)
	assert_eq(o.statuts[0].tours, 5)


# --- Doubles, IA, boss, arrêtés

func test_double_demande_un_partenaire_pret() -> void:
	var red := Fabrique.heros(r, "perso.red", {techs = ["competence.test_double"]})
	var v := Fabrique.heros(r, "perso.violette", {techs = ["competence.test_double"]})
	var c := _combat([red, v], ["ennemi.test_commun"])
	c.file_prets = [red]
	assert_eq(c.raison_refus(red, "competence.test_double"), "partenaires")
	c.file_prets = [red, v]
	assert_eq(c.raison_refus(red, "competence.test_double"), "")
	c.executer(Commande.creer(red, Commande.COMPETENCE, "competence.test_double", [c.ennemis[0]], [v]))
	assert_eq(v.pt, v.pt_max() - 3)
	assert_eq(c.file_prets.size(), 0)


func test_muet_bloque_les_doubles() -> void:
	var red := Fabrique.heros(r, "perso.red", {techs = ["competence.test_double"]})
	var v := Fabrique.heros(r, "perso.violette")
	var c := _combat([red, v], ["ennemi.test_commun"])
	c.file_prets = [red, v]
	c.effets.appliquer_statut("statut.muet", null, red)
	assert_eq(c.raison_refus(red, "competence.test_double"), "bloque")


func test_boss_attaque_annoncee_en_phase_2() -> void:
	var c := _combat(["perso.red"], ["ennemi.test_boss"], 3)
	var boss: Unite = c.ennemis[0]
	boss.pv = boss.pv_max() / 2 + 1
	c.effets.appliquer([{type = "degats", stat = "stat.attaque", element = "element.neutre", puissance = 1.0}], c.heros[0], boss)
	assert_eq(boss.phase, 2)
	var vu := false
	for i in 20:
		boss.jauge = 100.0
		c.avancer(0.0001)
		if not boss.preparation.is_empty():
			vu = true
			break
	assert_true(vu, "l'onde est annoncée")
	assert_eq(_evenements(c, "attaque_preparee").size(), 1)
	boss.jauge = 100.0
	c.avancer(0.0001)
	assert_true(_evenements(c, "tech_lancee").any(func(e): return e.competence == "competence.test_boss_onde"))


func test_charge_ne_part_pas_si_l_equipe_attend() -> void:
	var boss := Fabrique.ennemi(r, "ennemi.boss_detente_gaz")
	boss.ia = [{action = "competence.attaque", cible = "heros_aleatoire", poids = 1, charge = true}]
	var red := Fabrique.heros(r, "perso.red")
	var c := _combat([red], [boss])
	var s := Secrets.new(r, {})
	s.ecouter(c.bus)
	boss.jauge = 100.0
	c.avancer(0.0001)
	assert_false(boss.charge.is_empty())
	for i in 3:
		c.file_prets = [red]
		c.executer(Commande.creer(red, Commande.PASSER))
		boss.jauge = 100.0
		c.avancer(0.0001)
	assert_eq(_evenements(c, "charge_annulee").size(), 1)
	assert_eq(s.lire("actions_pendant_charge"), 0)


func test_arrete_de_terrain_et_passif_de_red() -> void:
	var red := Fabrique.heros(r, "perso.red", {techs = ["competence.test_red_choc"]})
	var red_sain := Fabrique.heros(r, "perso.red", {techs = ["competence.test_red_choc"], sain = true})
	var c := _combat([red, red_sain], ["ennemi.test_commun"])
	# un arrêté : statut de portée combat qui interdit la foudre
	var arrete := {id = "statut.muet", tours = 3, cumul = 1, source = c.ennemis[0]}
	c.terrain.append(arrete)
	assert_eq(red.regles("bloquer_tags").size(), 1)
	assert_eq(red_sain.regles("bloquer_tags").size(), 0, "Désobéissance")


# --- Secrets, progression, économie, sauvegarde

func test_compteurs_et_conditions() -> void:
	var s := Secrets.new(r, {})
	var bus := Bus.new()
	s.ecouter(bus)
	bus.emettre("tech_lancee", {perso = "perso.violette", element = "element.thermique_chaud", tags = []})
	bus.emettre("tech_lancee", {perso = "perso.violette", element = "element.thermique_froid", tags = []})
	var cond: Array = r.obtenir("chapitre.ch1_centrale").secret.conditions
	assert_true(s.evaluer(cond))
	bus.emettre("tech_lancee", {perso = "perso.violette", element = "element.thermique_froid", tags = []})
	assert_false(s.evaluer(cond))


func test_replique_de_progres() -> void:
	var s := Secrets.new(r, {})
	s.secret = r.obtenir("chapitre.ch1_centrale").secret
	var bus := Bus.new()
	s.ecouter(bus)
	bus.emettre("tech_lancee", {perso = "perso.violette", element = "element.thermique_froid", tags = []})
	assert_eq(bus.journal.filter(func(e): return e.evenement == "secret_progres").size(), 0, "s'éloigne")
	bus.emettre("tech_lancee", {perso = "perso.violette", element = "element.thermique_chaud", tags = []})
	assert_eq(bus.journal.filter(func(e): return e.evenement == "secret_progres").size(), 1, "se rapproche")


func test_progression() -> void:
	var e := Progression.nouvelle_partie(r)
	assert_eq(Progression.chapitres_disponibles(r, e), ["chapitre.prologue"])
	assert_eq(Progression.rang_debloque(r, e), 1)
	Progression.commencer_chapitre(r, e, "chapitre.prologue", [])
	Progression.finir_chapitre(r, e)
	assert_eq(Progression.chapitres_disponibles(r, e), ["chapitre.ch1_centrale"])
	assert_eq(Progression.rang_debloque(r, e), 2)
	assert_eq(Progression.partenaires_a_choisir(r, e, "chapitre.ch1_centrale"), 0, "Red + Violette")
	Progression.commencer_chapitre(r, e, "chapitre.ch1_centrale", [])
	Progression.finir_chapitre(r, e)
	assert_has(e.recrues, "perso.violette")
	assert_eq(Progression.mondes_finis(r, e), 1)
	assert_eq(Progression.partenaires_a_choisir(r, e, "chapitre.ch2_fontaine"), 1)
	assert_eq(Progression.chapitres_disponibles(r, e, true), ["chapitre.ch2_fontaine", "chapitre.test"])


func test_secret_reussi_rend_sain() -> void:
	var e := Progression.nouvelle_partie(r)
	Progression.commencer_chapitre(r, e, "chapitre.test", [])
	var s := Progression.secrets(r, e)
	s.ajouter("techs_lancees_element", "perso.violette", "element.thermique_chaud")
	s.ajouter("techs_lancees_element", "perso.violette", "element.thermique_froid")
	var res := Progression.finir_chapitre(r, e)
	assert_true(res.secret_reussi)
	assert_has(e.persos_sains, "perso.violette")


func test_fins() -> void:
	var e := Progression.nouvelle_partie(r)
	e.chapitres_finis = ["chapitre.prologue", "chapitre.ch1_centrale", "chapitre.ch2_fontaine", "chapitre.ch3_tranchee",
			"chapitre.ch4_bassin", "chapitre.ch5_bureaux", "chapitre.libre_datacenter"]
	assert_eq(Progression.fin(r, e), "fin.1")
	e.chapitres_finis += ["chapitre.libre_detente_gaz", "chapitre.libre_egouts"]
	assert_eq(Progression.fin(r, e), "fin.2")
	e.persos_sains = ["perso.red", "perso.violette", "perso.barbe_bleue", "perso.blanchard", "perso.le_roux",
			"perso.rosie", "perso.olivier", "perso.jaunathan", "perso.brunehilde"]
	assert_eq(Progression.fin(r, e), "fin.3")


func test_techs_de_test_seulement_en_test() -> void:
	var e := Progression.nouvelle_partie(r)
	assert_false("competence.test_red_choc" in Progression.techs(r, e, "perso.red"))
	e.chapitre = "chapitre.test"
	assert_true("competence.test_red_choc" in Progression.techs(r, e, "perso.red"))


func test_economie() -> void:
	var e := Progression.nouvelle_partie(r)
	assert_eq(Economie.acheter(r, e, "objet.petit_soin"), "billets")
	e.billets = 1000
	for i in 9:
		assert_eq(Economie.acheter(r, e, "objet.petit_soin"), "")
	assert_eq(Economie.acheter(r, e, "objet.petit_soin"), "plein")
	assert_eq(Economie.acheter(r, e, "objet.potion_ignore"), "non_vendu")
	assert_eq(e.billets, 1000 - 9 * int(r.obtenir("objet.petit_soin").prix))


func test_sauvegarde_aller_retour() -> void:
	var e := Progression.nouvelle_partie(r)
	e.billets = 42
	e.inventaire = {"objet.reveil": 2}
	e.chapitres_finis = ["chapitre.prologue"]
	assert_true(Sauvegarde.ecrire(e, 99))
	var lu := Sauvegarde.lire(99)
	assert_eq(lu.billets, 42)
	assert_eq(int(lu.inventaire["objet.reveil"]), 2)
	assert_eq(lu.chapitres_finis, ["chapitre.prologue"])
	DirAccess.remove_absolute(Sauvegarde.chemin(99))


func test_passif_rosie_choisit_et_garde_son_type() -> void:
	var rosie := Fabrique.heros(r, "perso.rosie", {sain = true})
	var normale := Fabrique.heros(r, "perso.rosie")
	var c := _combat([rosie, normale], [Fabrique.ennemi(r, "ennemi.test_commun")])
	assert_true(c.types_a_choisir(normale).is_empty())
	var types := c.types_a_choisir(rosie)
	assert_false(r.balance("regles.element_neutre") in types)
	assert_true("element.eau" in types)
	c.choisir_type(rosie, "element.eau")
	assert_eq(rosie.type_actuel, "element.eau")
	assert_eq(rosie.type_choisi, "element.eau")
	c.effets.changer_type(rosie, "element.foudre")
	assert_eq(rosie.type_actuel, "element.eau", "elle garde son type")
	assert_true(IA.choisir_type(c, rosie) in types)
