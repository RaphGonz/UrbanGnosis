class_name Declencheurs
extends RefCounted
## Correspondance entre un déclencheur de données ({evenement, perso, numero, ...}) et un événement du bus.
## Clés spéciales : numero (n-ième occurrence), meme_combat (n-ième défaite du même combat).

const SPECIALES := ["evenement", "numero", "meme_combat", "quand"]


## compte = nombre d'occurrences de cet événement correspondant (celle-ci comprise).
static func correspond(declencheur: Dictionary, evenement: Dictionary, compte := 1) -> bool:
	if declencheur.get("evenement") != evenement.get("evenement"):
		return false
	for k in declencheur:
		if k in SPECIALES:
			continue
		if not evenement.has(k) or str(evenement[k]) != str(declencheur[k]):
			return false
	if declencheur.has("numero") and compte != int(declencheur.numero):
		return false
	if declencheur.has("meme_combat") and int(evenement.get("meme_combat", 0)) != int(declencheur.meme_combat):
		return false
	return true


## Correspondance sans le compte (pour compter les occurrences).
static func correspond_sans_compte(declencheur: Dictionary, evenement: Dictionary) -> bool:
	var d := declencheur.duplicate()
	d.erase("numero")
	return correspond(d, evenement)
