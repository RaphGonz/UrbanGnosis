class_name Alea
extends RefCounted
## Aléatoire injecté, à graine : combats reproductibles pour les tests et la simulation.

var _rng := RandomNumberGenerator.new()


func _init(graine: int = 0) -> void:
	_rng.seed = graine


func reel(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


func entier(a: int, b: int) -> int:
	return _rng.randi_range(a, b)


## Vrai avec une chance en % (0–100).
func chance(pourcent: float) -> bool:
	return _rng.randf() * 100.0 < pourcent


func choisir(liste: Array) -> Variant:
	return null if liste.is_empty() else liste[_rng.randi_range(0, liste.size() - 1)]


## Index tiré selon des poids.
func pondere(poids: Array) -> int:
	var total := 0.0
	for p in poids:
		total += p
	var t := _rng.randf() * total
	for i in poids.size():
		t -= poids[i]
		if t < 0.0:
			return i
	return poids.size() - 1
