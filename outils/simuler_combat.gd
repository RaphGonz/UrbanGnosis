extends SceneTree
## Simulateur headless : N combats par cas, rapport comparé aux cibles de balance.json (rythme_cibles).
##
## godot --headless -s outils/simuler_combat.gd -- 1000
## godot --headless -s outils/simuler_combat.gd -- 500 --chapitre chapitre.test --mondes 0
##
## Par défaut : chaque groupe et le boss de chaque chapitre qui a des groupes, avec l'équipe du chapitre
## (protagoniste + partenaires génériques pris parmi les persos, puis la recrue).
## Les héros jouent avec IA.choisir_heros (meilleure tech, cible la plus faible).
## Durée = temps ATB + actions × simulation.secondes_par_action (animations et choix).

const PAS_S := 0.05


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var n := 1000
	var filtre := ""
	var mondes := -1
	var i := 0
	while i < args.size():
		match args[i]:
			"--chapitre":
				filtre = args[i + 1]
				i += 1
			"--mondes":
				mondes = int(args[i + 1])
				i += 1
			_:
				if args[i].is_valid_int():
					n = int(args[i])
		i += 1
	var r := Registre.new()
	if not r.charger("res://data"):
		printerr("\n".join(r.erreurs))
		quit(1)
		return
	print("Simulation : %d combats par cas\n" % n)
	print("%-44s %8s %8s %8s %9s  %s" % ["Cas", "Victoire", "Tours/h", "Durée", "PV perdus", "Cibles"])
	var hors_cible := 0
	for cas in _cas(r, filtre, mondes):
		var res := _simuler(r, cas, n)
		var cible: Dictionary = r.balance("rythme_cibles." + ("boss" if cas.boss else "normal"))
		var ok := _dans(res.tours, cible.tours_par_heros) and _dans(res.duree, cible.duree_s) \
				and _dans(res.pv_perdus, cible.pv_perdus)
		if not ok:
			hors_cible += 1
		print("%-44s %7.1f%% %8.1f %7.0fs %8.0f%%  %s" % [cas.nom.left(44), res.victoire * 100.0, res.tours,
				res.duree, res.pv_perdus * 100.0, "ok" if ok else "HORS CIBLE"])
	print("\n%d cas hors cible. Cibles : normal %s, boss %s (balance.json, rythme_cibles)." % [hors_cible,
			JSON.stringify(r.balance("rythme_cibles.normal")), JSON.stringify(r.balance("rythme_cibles.boss"))])
	quit(0)


func _dans(v: float, borne: Array) -> bool:
	return v >= float(borne[0]) and v <= float(borne[1])


func _cas(r: Registre, filtre: String, mondes_force: int) -> Array:
	var sortie := []
	for ch in r.ids("chapitre"):
		if filtre != "" and ch != filtre:
			continue
		var d := r.obtenir(ch)
		if d.groupes.is_empty():
			continue
		var etat := _etat(r, ch, mondes_force)
		for g in d.groupes:
			sortie.append({nom = "%s, %s" % [ch.trim_prefix("chapitre."), g.trim_prefix("groupe.")],
					etat = etat, ennemis = r.obtenir(g).ennemis, boss = false})
		sortie.append({nom = "%s, boss" % ch.trim_prefix("chapitre."), etat = etat, ennemis = [d.boss], boss = true})
	return sortie


## Équipe du chapitre : protagoniste, recrue du chapitre, puis d'autres persos jusqu'à la taille.
func _etat(r: Registre, chapitre: String, mondes_force: int) -> EtatPartie:
	var e := Progression.nouvelle_partie(r)
	var d := r.obtenir(chapitre)
	var finis := []
	for c in r.ids("chapitre"):
		var g: String = r.obtenir(c).groupe
		if g == "prologue" and d.groupe != "prologue":
			finis.append(c)
	e.chapitres_finis = finis
	var mondes: int = mondes_force if mondes_force >= 0 else maxi(0, int(d.ordre) - 1 if d.ordre != null else 0)
	for c in r.ids("chapitre"):
		if mondes <= 0:
			break
		if r.obtenir(c).groupe in ["fixe", "libre"] and c != chapitre:
			e.chapitres_finis.append(c)
			mondes -= 1
	e.chapitre = chapitre
	var equipe := [Progression.protagoniste(r)]
	if d.get("recrue") != null and not d.recrue in equipe:
		equipe.append(d.recrue)
	for p in r.ids("perso"):
		if equipe.size() >= Progression.taille_equipe(r, chapitre):
			break
		if not p in equipe:
			equipe.append(p)
	e.equipe = equipe.slice(0, Progression.taille_equipe(r, chapitre))
	return e


func _simuler(r: Registre, cas: Dictionary, n: int) -> Dictionary:
	var victoires := 0
	var tours := 0.0
	var duree := 0.0
	var pv_perdus := 0.0
	for k in n:
		var heros := []
		for p in cas.etat.equipe:
			heros.append(Progression.unite_heros(r, cas.etat, p))
		var ennemis := []
		for id in cas.ennemis:
			ennemis.append(Fabrique.ennemi(r, id, Progression.mondes_finis(r, cas.etat), heros.size()))
		var c := Combat.new(r, Alea.new(k + 1), Bus.new(), heros, ennemis,
				{mondes_finis = Progression.mondes_finis(r, cas.etat)})
		c.demarrer()
		for h in c.heros:
			if not c.types_a_choisir(h).is_empty():
				c.choisir_type(h, IA.choisir_type(c, h))
		while c.etat == Combat.EN_COURS and c.duree_s < 900.0:
			c.avancer_jusqu_au_choix(PAS_S, 900.0)
			if c.etat == Combat.EN_COURS and not c.file_prets.is_empty():
				c.executer(IA.choisir_heros(c, c.file_prets[0]))
		if c.etat == Combat.VICTOIRE:
			victoires += 1
		var actions := 0
		for u in heros + ennemis:
			actions += u.tours_joues
		var t := 0.0
		var max_pv := 0.0
		var reste := 0.0
		for h in heros:
			t += h.tours_joues
			max_pv += h.pv_max()
			reste += h.pv
		tours += t / heros.size()
		duree += c.duree_s + actions * float(r.balance("simulation.secondes_par_action"))
		c.liberer()
		pv_perdus += 1.0 - reste / max_pv
	return {victoire = float(victoires) / n, tours = tours / n, duree = duree / n, pv_perdus = pv_perdus / n}
