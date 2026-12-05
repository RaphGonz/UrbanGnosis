class_name Economie
extends RefCounted
## Billets, inventaire (max par objet) et distributeur.


## "" si l'achat réussit ; sinon "non_vendu", "billets" ou "plein".
static func acheter(r: Registre, etat: EtatPartie, objet: String) -> String:
	var d := r.obtenir(objet)
	if d.get("prix") == null or not d.get("vendu", true):
		return "non_vendu"
	if etat.billets < int(d.prix):
		return "billets"
	if ajouter_objet(r, etat, objet) == 0:
		return "plein"
	etat.billets -= int(d.prix)
	return ""


## Ajoute jusqu'à n objets sans dépasser le maximum ; renvoie le nombre ajouté.
static func ajouter_objet(r: Registre, etat: EtatPartie, objet: String, n := 1) -> int:
	var maxi := int(r.balance("inventaire.max_par_objet"))
	var avant := int(etat.inventaire.get(objet, 0))
	var apres := mini(maxi, avant + n)
	etat.inventaire[objet] = apres
	return apres - avant
