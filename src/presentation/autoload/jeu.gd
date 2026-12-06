extends Node
## Autoload : déroulement de la partie. Titre → hub → chapitre (carte, combats, boss) → pièce + tech → hub … → fin.
## Le bus de partie reçoit les événements du moteur et de la carte ; SMS et scènes s'y déclenchent.

signal combat_termine(resultat: String)

const CARTE_HUB := "cartes/hub.tscn"
const SCENE_TITRE := "res://src/presentation/titre.tscn"
const SCENE_VUE_COMBAT := "res://src/presentation/combat/vue_combat.gd"

var etat: EtatPartie
var bus := Bus.new()
var secrets: Secrets
var partenaires_choisis: Array = []   ## au hub, pour le prochain chapitre
var carte: Node = null                ## carte affichée (racine Carte)
var marqueur_arrivee := ""
var en_combat := false
var vue_combat: Node = null
var combat_auto := false             ## les héros jouent seuls (debug, test de fumée)


func r() -> Registre:
	return Donnees.registre


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bus.ecouter(_sur_evenement, 0)


func regles_presentation() -> Dictionary:
	return r().table("feedback.json").get("regles", {})


# --- Partie

func nouvelle_partie() -> void:
	etat = Progression.nouvelle_partie(r())
	partenaires_choisis = []
	aller_au_hub()


## Carte lancée seule depuis l'éditeur : partie neuve, chapitre de la carte commencé.
func demarrer_depuis_carte(chapitre: String) -> void:
	etat = Progression.nouvelle_partie(r())
	if chapitre != "" and r().contient(chapitre):
		Progression.commencer_chapitre(r(), etat, chapitre, [])
	_brancher_secrets()


func continuer() -> void:
	etat = Sauvegarde.lire(1)
	if etat == null:
		nouvelle_partie()
		return
	_brancher_secrets()
	if etat.chapitre != "":
		changer_carte(r().obtenir(etat.chapitre).carte, etat.position.get("marqueur", ""))
	else:
		aller_au_hub()


func sauvegarder(marqueur := "") -> void:
	etat.position = {marqueur = marqueur}
	Sauvegarde.ecrire(etat, 1)
	Interface.notifier(Interface.t("texte.ui.sauvegarde_faite"))


func retour_titre() -> void:
	get_tree().paused = false
	etat = null
	get_tree().change_scene_to_file(SCENE_TITRE)


func aller_au_hub() -> void:
	etat.chapitre = ""
	etat.equipe = [Progression.protagoniste(r())]
	_brancher_secrets()
	changer_carte(CARTE_HUB)


func changer_carte(chemin: String, marqueur := "") -> void:
	marqueur_arrivee = marqueur
	if not ResourceLoader.exists("res://" + chemin):
		Interface.notifier(Interface.t("texte.ui.carte_absente") + " " + chemin, 4.0)
		return
	await Interface.fondu(true, 0.15)
	get_tree().change_scene_to_file("res://" + chemin)
	await get_tree().process_frame
	await get_tree().process_frame
	Interface.fondu(false, 0.15)


## Appelé par la carte quand elle est prête.
func carte_prete(c: Node) -> void:
	carte = c
	var chapitre: String = c.chapitre
	var musiques: Dictionary = regles_presentation().get("musiques", {})
	if chapitre == "":
		Audio.musique(musiques.get("hub", ""))
	elif r().contient(chapitre):
		Audio.musique(r().obtenir(chapitre).get("musique", ""))


# --- Hub

func commencer_chapitre(chapitre: String) -> void:
	Progression.commencer_chapitre(r(), etat, chapitre, partenaires_choisis.duplicate())
	partenaires_choisis = []
	_brancher_secrets()
	await changer_carte(r().obtenir(chapitre).carte)
	bus.emettre("chapitre_debut", {chapitre = chapitre})


func _brancher_secrets() -> void:
	if secrets:
		bus.retirer(secrets._sur_evenement)
	secrets = Progression.secrets(r(), etat)
	secrets.ecouter(bus)


# --- Combat

## ennemis : ennemi.* ; cle : groupe ou boss (pour ne pas les refaire).
func lancer_combat(ennemis: Array, cle: String, position: Vector2) -> String:
	if en_combat or carte == null:
		return ""
	en_combat = true
	var vue: Node2D = load(SCENE_VUE_COMBAT).new()
	vue.position = position
	carte.add_child(vue)
	vue_combat = vue
	var resultat: String = await vue.jouer(ennemis, cle)
	vue_combat = null
	en_combat = false
	if resultat == Combat.VICTOIRE:
		if not cle in etat.groupes_vaincus:
			etat.groupes_vaincus.append(cle)
		etat.defaites.erase(cle)
		bus.emettre("combat_fin", {chapitre = etat.chapitre, groupe = cle})
	combat_termine.emit(resultat)
	return resultat


## Défaite : compte, SMS d'aide, mode stagiaire proposé une fois.
func noter_defaite(cle: String) -> void:
	var n := int(etat.defaites.get(cle, 0)) + 1
	etat.defaites[cle] = n
	bus.emettre("defaite", {meme_combat = n, groupe = cle})
	if n >= int(r().balance("defaite.mode_stagiaire_apres_defaites")) and not etat.stagiaire_propose:
		etat.stagiaire_propose = true
		etat.stagiaire = await Interface.oui_non(Interface.t("texte.ui.proposer_stagiaire"))


## Boss du chapitre vaincu : pièce + nouvelle tech, puis hub (ou fin après la finale).
func boss_vaincu(totaux_carte: Dictionary) -> void:
	var chapitre := etat.chapitre
	var d := r().obtenir(chapitre)
	var res := Progression.finir_chapitre(r(), etat, totaux_carte)
	var texte := Interface.t(d.get("piece", "")) if d.get("piece") != null else ""
	for tech in res.nouvelles_techs:
		texte += "\n" + Interface.t("texte.ui.nouvelle_tech") + " " + Interface.nom(tech)
	var piece: Dictionary = _retour("piece_et_tech")
	if texte.strip_edges() != "":
		Audio.evenement("piece_et_tech")
		await Interface.ecran(texte, float(piece.get("duree_ms", 4000)) / 1000.0)
	if d.groupe == "finale":
		await jouer_fin()
	else:
		Sauvegarde.ecrire(etat, 1)
		aller_au_hub()


func jouer_fin() -> void:
	var f := Progression.fin(r(), etat)
	etat.fin = f
	if f != "":
		var d := r().obtenir(f)
		if d.has("scene"):
			await Interface.jouer_scene(d.scene)
		await Interface.ecran(Interface.t(d.nom), 6.0)
	retour_titre()


func _retour(evenement: String) -> Dictionary:
	for rt in r().table("feedback.json").get("retours", []):
		if rt.evenement == evenement:
			return rt
	return {}


# --- SMS de Spam et scènes déclenchées par les événements

func _sur_evenement(e: Dictionary) -> void:
	if etat == null:
		return
	var chapitre := etat.chapitre
	var spam: Variant = r().table("dialogues/spam.json")
	if spam != null:
		for s in spam.get("sms", []):
			if s.id in etat.sms_recus or (s.chapitre != null and s.chapitre != chapitre):
				continue
			if not Declencheurs.correspond_sans_compte(s.declencheur, e):
				continue
			var cle := "sms:%s" % s.id
			etat.occurrences[cle] = int(etat.occurrences.get(cle, 0)) + 1
			if Declencheurs.correspond(s.declencheur, e, etat.occurrences[cle]):
				etat.sms_recus.append(s.id)
				Audio.evenement("sms_recu")
				Interface.dire.call_deferred([{qui = spam.perso, texte = s.texte}])
	var scenes: Variant = r().table("scenes.json")
	if scenes != null:
		for sc in scenes.get("scenes", []):
			if not sc.has("declencheur") or sc.chapitre != chapitre:
				continue
			var cle := "scene:%s" % sc.id
			if cle in etat.objets_pris or not Declencheurs.correspond(sc.declencheur, e):
				continue
			etat.objets_pris.append(cle)
			Interface.dire.call_deferred(sc.lignes)


# --- Debug

func debug_finir_chapitres(n: int) -> void:
	for i in n:
		var dispo := Progression.chapitres_disponibles(r(), etat).filter(func(c): return r().obtenir(c).groupe != "finale")
		if dispo.is_empty():
			return
		Progression.commencer_chapitre(r(), etat, dispo[0], [])
		Progression.finir_chapitre(r(), etat)
	aller_au_hub()
