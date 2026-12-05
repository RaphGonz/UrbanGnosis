class_name Bus
extends RefCounted
## Bus d'événements : file + observateurs avec priorités (la plus haute d'abord).
## Le moteur émet ; les secrets, les dialogues et la présentation écoutent.

## Événements émis depuis le dernier vider(), dans l'ordre.
var journal: Array[Dictionary] = []
var _ecouteurs: Array = []  # [priorite, Callable]


func ecouter(rappel: Callable, priorite := 0) -> void:
	_ecouteurs.append([priorite, rappel])
	_ecouteurs.sort_custom(func(a, b): return a[0] > b[0])


func retirer(rappel: Callable) -> void:
	_ecouteurs = _ecouteurs.filter(func(e): return e[1] != rappel)


func emettre(nom: String, donnees := {}) -> void:
	var e := donnees.duplicate()
	e["evenement"] = nom
	journal.append(e)
	for ec in _ecouteurs.duplicate():
		ec[1].call(e)


func vider() -> Array[Dictionary]:
	var j := journal
	journal = []
	return j
