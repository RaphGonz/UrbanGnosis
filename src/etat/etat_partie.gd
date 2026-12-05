class_name EtatPartie
extends RefCounted
## État d'une partie : seulement des IDs et des valeurs (règle 2). Sauvegardé tel quel.

const VERSION := 1

var chapitre := ""            ## chapitre en cours ("" = au hub)
var chapitres_finis: Array = []
var recrues: Array = []       ## persos recrutés (le protagoniste compris)
var equipe: Array = []        ## persos de l'équipe du chapitre en cours
var persos_sains: Array = []
var pv := {}                  ## perso → PV actuels
var pt := {}                  ## perso → PT actuels
var billets := 0
var inventaire := {}          ## objet → quantité
var groupes_vaincus: Array = []
var objets_pris: Array = []   ## "carte:nœud" des coffres ouverts, câbles débranchés, zones vues
var compteurs := {}           ## compteurs du secret du chapitre en cours
var defaites := {}            ## groupe → défaites d'affilée
var stagiaire_propose := false
var stagiaire := false
var sms_recus: Array = []
var bestiaire := {}           ## ennemi → {faiblesse_connue}
var position := {}            ## {carte, marqueur}
var occurrences := {}         ## clé de déclencheur → nombre (dialogues, SMS)
var fin := ""


func vers_dict() -> Dictionary:
	var d := {version = VERSION}
	for p in _proprietes():
		d[p] = get(p)
	return d


static func depuis_dict(d: Dictionary) -> EtatPartie:
	var e := EtatPartie.new()
	for p in e._proprietes():
		if d.has(p):
			var v: Variant = d[p]
			if v is float and typeof(e.get(p)) == TYPE_INT:
				v = int(v)
			e.set(p, v)
	return e


func _proprietes() -> Array:
	var sortie := []
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			sortie.append(p.name)
	return sortie
