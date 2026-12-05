class_name Commande
extends RefCounted
## Ce que fait une unité à son tour. Le joueur et l'IA produisent la même Commande.

const COMPETENCE := "competence"
const OBJET := "objet"
const CHANGER_MODE := "changer_mode"
const PASSER := "passer"
const PREPARER := "preparer"  ## IA : annonce une attaque, jouée au tour suivant
const CHARGER := "charger"    ## IA : commence une charge

var acteur: Unite
var type := COMPETENCE
var action := ""            ## competence.*, objet.* ou element.* (mode)
var cibles: Array = []      ## Unite visées (avant la zone)
var participants: Array = [] ## autres héros d'une double ou triple


static func creer(p_acteur: Unite, p_type: String, p_action := "", p_cibles := [], p_participants := []) -> Commande:
	var c := Commande.new()
	c.acteur = p_acteur
	c.type = p_type
	c.action = p_action
	c.cibles = p_cibles
	c.participants = p_participants
	return c
