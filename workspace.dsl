workspace "Urban Gnosis" "Architecture data-driven. Source de vérité : data/. Fichier généré depuis data/ : ne pas éditer les valeurs à la main." {

    model {
        joueur = person "Joueur" "Joue sur PC, clavier ou manette."
        createur = person "Raphael" "Dessine, chante, choisit, teste le soir."
        claude_code = softwareSystem "Claude Code" "Écrit le code et les données la nuit, lance validateur et tests, écrit NIGHT_REPORT.md." {
            tags "Externe"
        }
        ia_image = softwareSystem "IA d'image" "Fait les poses à partir des dessins." {
            tags "Externe"
        }
        suno = softwareSystem "Suno" "Fait les morceaux à partir des mélodies chantées." {
            tags "Externe"
        }

        jeu = softwareSystem "Urban Gnosis" "RPG ATB à la Chrono Trigger, Godot 4, PC." {

            donnees = container "Données de contenu" "Tout le contenu du jeu. Aucun contenu dans le code." "JSON + JSON Schema, cartes Godot" {
                properties {
                    "regle.ids" "IDs textuels stables avec préfixe : perso., element., statut., competence., objet., ennemi., archetype., groupe., chapitre., passif., fin., stat., texte."
                    "regle.tables" "balance, stats, elements, statuts, competences, objets, personnages, ennemis, groupes_ennemis, chapitres/*, fins, feedback, dialogues/*, textes/fr"
                    "regle.cartes" "cartes/*.tscn : peintes dans l'éditeur ; marqueurs (combat, coffre, porte, pnj, zone de dialogue...) avec un ID de data/"
                }
            }

            regles = container "Moteur de règles" "Code pur : ne connaît ni Node, ni scène, ni son. Reçoit des Commandes, émet des événements." "GDScript, classes RefCounted" {
            registre = component "Registre de données" "Charge data/, vérifie, donne chaque définition par ID. Rechargement à chaud en développement." "GDScript"
            calc_stats = component "Calculateur de stats" "Stats finales d'une unité à partir de la base, des mondes finis et des modificateurs." "GDScript" {
                properties {
                    "regle.pipeline_modificateurs" "base -> + plats (équipement) -> x (1 + somme des % des buffs) -> x chaque multiplicateur (statuts) -> bornes de la stat -> arrondi"
                    "formule.croissance_equipe" "stat = base x (1 + 0.25 x mondes_finis), vitesse exclue"
                    "formule.croissance_ennemis" "stat = base x (1 + 0.2 x mondes_finis), vitesse exclue"
                    "formule.stats_perso" "stats_monde_0 = base de Red (référence, multiplicateurs 1,0) x multiplicateur du perso, arrondi"
                    "pattern.type_object" "Un perso, un archétype ou un ennemi est une entrée de données, pas une classe."
                }
            }
            combat = component "Résolveur de combat" "Jauges ATB, tours, file de Commandes, victoire et défaite." "GDScript" {
                properties {
                    "formule.jauge_atb" "jauge += vitesse x 5 x dt (s), plein à 100"
                    "formule.jauge_depart" "vitesse x 3 + aleatoire(0, 20)"
                    "regle.mode_attente" "En mode attente, les jauges s'arrêtent quand un sous-menu est ouvert."
                    "regle.ordre_tour" "1 jauge pleine -> 2 statuts debut_tour -> 3 si paralysé ou KO : tour passé -> 4 choix (joueur ou IA) = Commande -> 5 coût payé, cible tirée si acouphène -> 6 effets dans l'ordre, par cible -> 7 statuts fin_tour, durées -1, expirations -> 8 compteurs des secrets -> 9 victoire ou défaite"
                    "regle.equipe" "prologue 1 héros, chapitre 1 2, ensuite 3 ; Red toujours présent ; pas de changement pendant le combat"
                    "regle.boss" "PV x (héros / 3) ; phase 2 à 50 % des PV"
                    "regle.defaite" "reprise au début du combat, aucune perte ; SMS d'aide après 3 défaites ; mode stagiaire proposé après 5 (dégâts reçus x0.75)"
                    "regle.fuite" "maintien 1 s, impossible contre un boss"
                    "pattern.state" "Machine du combat : attente_jauge -> choix -> resolution -> fin_tour -> victoire | defaite."
                    "pattern.command" "Joueur et IA produisent les mêmes Commandes : aperçu, combat auto, rejeu, tests headless."
                }
            }
            effets = component "Résolveur d'effets" "Exécute les primitives des techs, objets, statuts et passifs." "GDScript" {
                properties {
                    "formule.degats" "arrondi(puissance x stat x 50 / (50 + défense) x aléa(0.9-1.1) x élément x critique), minimum 1"
                    "formule.critique" "5 % de chance, x1.5"
                    "formule.element" "bat x1.5 ; même type x0.5 ; sinon x1.0 ; type de la cible = type actuel (mode de Violette ; Rosie, Multimodal : dernier type reçu)"
                    "regle.table_types" "foudre > travaux, gaz ; eau > foudre, chimie ; thermique_froid > travaux ; thermique_chaud > travaux ; chimie > travaux ; gaz > travaux, thermique_froid, thermique_chaud ; travaux > boue, eau, fibre ; boue > eau, foudre"
                    "regle.faiblesse" "toucher une faiblesse donne +25 de jauge à l'attaquant"
                    "formule.zone" "x0.7 par cible pour ligne, cercle, cône, tous"
                    "formule.soin" "puissance x magie, sans défense"
                    "regle.rangs_techs" "r1 1.5/3 PT (debut_prologue) ; r2 1.5/3 PT (fin_prologue) ; r3 1.8/5 PT (mondes_finis_1) ; r4 1.8/5 PT (mondes_finis_2) ; r5 2.2/7 PT (mondes_finis_3) ; r6 2.2/7 PT (mondes_finis_4) ; r7 2.6/10 PT (mondes_finis_5) ; r8 3.0/12 PT (mondes_finis_7)"
                    "regle.statuts" "poison 3t rafraichir ; brulure 3t cumuler max 3 ; embourbe 4t cumuler max 5 ; gele 2t rafraichir ; paralyse 1t ignorer ; acouphene 3t rafraichir ; muet 3t rafraichir ; fragile 3t rafraichir ; protege 3t rafraichir ; accelere 3t rafraichir ; ignore 3t rafraichir ; ko 0t ignorer"
                    "regle.primitives" "degats, soin, appliquer_statut, retirer_statut, modifier_stat, ressource, changer_type, invoquer, declencher (liste fermée)"
                    "regle.regles_statut_passif" "bloquer_action, cible_aleatoire, bloquer_tags, bloquer_changement_type, ignorer_regles_combat, immunite (liste fermée)"
                    "pattern.composition_effets" "Tech, objet, statut, passif = liste de primitives. Nouvelle primitive = seul changement de code autorisé pour du contenu."
                }
            }
            ia = component "IA ennemie" "Choisit une Commande dans une liste de comportements pondérés avec conditions (Strategy)." "GDScript" {
                properties {
                    "pattern.strategy" "Comportements pondérés lus dans ennemis.json ; aucune IA codée par ennemi."
                }
            }
            progression = component "Progression" "Mondes finis, techs débloquées, triples, Hôtel de Ville, fins." "GDScript" {
                properties {
                    "regle.progression" "Pas d'XP. Monde fini : bonus de stats (croissance) + 1 tech pour toute l'équipe (compteur commun)."
                    "regle.deblocages" "triples à 6 mondes finis ; Hôtel de Ville à 6 mondes finis dont les 5 fixes ; tech 8 au 7e monde"
                    "regle.structure" "prologue, 5 mondes fixes (4, 2, 8, 5, 7), 3 libres (3, 6, 9), finale"
                    "regle.fins" "fin 1 : 6-7 pièces ; fin 2 : 8 pièces ; fin 3 : 8 pièces et 8 persos sains"
                }
            }
            secrets = component "Compteurs et secrets" "Compteurs du chapitre, conditions des secrets, état normal / sain, passifs sains." "GDScript" {
                properties {
                    "regle.etats" "2 états par perso : normal, sain. Les répliques 'progres' sont dites quand un compteur va dans le bon sens."
                    "regle.echec" "L'échec n'est jamais annoncé."
                    "regle.verification" "fin du boss du chapitre ; Red au début de la finale (8 persos sains)"
                    "regle.indices" "SMS ironiques de Spam (type indice_secret)"
                    "passif.red" "Ses techs ignorent les arrêtés municipaux du Maire."
                    "passif.violette" "Changer de mode rend +50 de jauge ATB."
                    "passif.barbe_bleue" "Les soins qu'il reçoit valent +25 %."
                    "passif.blanchard" "Une fois par combat, il se relève d'un KO avec 1 PV."
                    "passif.le_roux" "Ses attaques de contact font +30 % de dégâts."
                    "passif.rosie" "Elle choisit son type au début du combat. Ses attaques de ce type font +20 %."
                    "passif.olivier" "Le statut Accéléré qu'il donne dure 2 tours de plus."
                    "passif.jaunathan" "Immunisé contre Acouphène et contre ses propres dégâts d'explosion."
                    "passif.brunehilde" "Le premier statut négatif reçu dans chaque combat est refusé."
                }
            }
            economie = component "Économie" "Billets, boutiques, inventaire." "GDScript" {
                properties {
                    "regle.billets" "seule récompense des combats ; aussi coffres et boss"
                    "regle.archetypes" "commun 5, rapide 4, lourd 8, boss 40 billets"
                    "regle.inventaire" "9 par objet"
                    "regle.monde" "5-6 combats fixes visibles, ennemis qui ne reviennent pas, 2 points de sauvegarde (soin complet)"
                    "regle.prix" "prix des potions à régler (jeu difficile voulu)"
                }
            }
            bus = component "Bus d'événements" "File d'événements du moteur : degats_infliges, statut_applique, ko, secret_progres, etc." "GDScript" {
                properties {
                    "pattern.observer" "La présentation s'abonne ; le moteur ne connaît pas ses abonnés."
                }
            }
            rng = component "Aléatoire à graine" "Seule source d'aléatoire. Injectée. Graine fixée en test et en simulation." "GDScript" {
                properties {
                    "pattern.injection" "Combats reproductibles pour les tests et la simulation."
                }
            }
            etat = component "État de partie" "PV, PT, inventaire, billets, mondes finis, persos sains, drapeaux. Seulement des IDs et des valeurs." "GDScript"
            }

            presentation = container "Présentation" "Scènes, interface, animations, sons. Écoute le bus ; envoie des Commandes." "Godot 4, GDScript" {
            carte = component "Scènes de carte" "Déplacement, collisions, caméra, équipe qui suit à la queue leu leu, PNJ, coffres, câbles, embranchements, zones de dialogue." "Godot"
            hub = component "Hub" "Scène entre deux chapitres : discuter, recruter les partenaires, choisir le chapitre (carrefour)." "Godot"
            scene_combat = component "Scène de combat" "Combat sur la carte sans transition, positions fixes, menus Attaque / Tech / Objet." "Godot"
            interface = component "Interface" "Menus, aperçu des actions, jauges, téléphone (dernier SMS = objectif), bestiaire." "Godot"
            retours = component "Système de retours" "Lit feedback.json : relie chaque événement à ses retours." "Godot" {
                tags "Feedback"
                properties {
                    "feedback.menu_curseur" "son+visuel ; 16 ms ; priorité 1 ; non passable"
                    "feedback.action_refusee" "visuel+son+texte ; 150 ms ; priorité 3 ; non passable"
                    "feedback.apercu_action" "visuel ; 0 ms ; priorité 2 ; non passable"
                    "feedback.attaque_debut" "visuel ; 150 ms ; priorité 3 ; non passable"
                    "feedback.degats_infliges" "arret_image+visuel+son+chiffre ; 600 ms ; priorité 5 ; non passable"
                    "feedback.critique" "arret_image+camera+chiffre+son ; 600 ms ; priorité 7 ; non passable"
                    "feedback.faiblesse_touchee" "texte+son ; 500 ms ; priorité 7 ; non passable"
                    "feedback.resistance" "chiffre+texte+son ; 400 ms ; priorité 4 ; non passable"
                    "feedback.barre_pv_change" "visuel ; 400 ms ; priorité 2 ; non passable"
                    "feedback.statut_applique" "visuel+son ; 300 ms ; priorité 4 ; non passable"
                    "feedback.ennemi_ko" "arret_image+visuel ; 400 ms ; priorité 5 ; non passable"
                    "feedback.ko_allie" "arret_image+visuel+son ; 500 ms ; priorité 10 ; non passable"
                    "feedback.attaque_preparee" "texte+visuel+son ; 800 ms ; priorité 8 ; non passable"
                    "feedback.boss_vaincu" "arret_image+visuel+son ; 1500 ms ; priorité 9 ; non passable"
                    "feedback.combat_victoire" "chiffre+son ; 1000 ms ; priorité 3 ; passable"
                    "feedback.piece_et_tech" "scene ; 4000 ms ; priorité 9 ; passable"
                    "feedback.defaite" "visuel+son ; 1000 ms ; priorité 10 ; non passable"
                    "feedback.sms_recu" "son+vibration+visuel ; 600 ms ; priorité 4 ; passable"
                    "feedback.replique_perso" "texte ; 1500 ms ; priorité 3 ; passable"
                    "feedback.billets_gagnes" "chiffre+son ; 500 ms ; priorité 2 ; non passable"
                    "regle.hitstop" "60 + 140 x (dégâts / PV max cible), entre 60 et 200 ms ; critique +50 ms ; cible tremble fort, attaquant faible"
                    "regle.durees" "entrée 16 ms ; transition 300 ms ; fin de combat 500 ms ; tech 2000 puis 1000 ms"
                    "regle.confort" "vitesse x1 / x2, curseur mémorisé, textes passables ligne par ligne, pause partout"
                    "regle.hierarchie_sons" "ko_allie > defaite > boss_vaincu > tech_apprise > critique > faiblesse_touchee > coup_boss > degats_infliges > statut_applique > billets_gagnes > menu > ambiance"
                    "pattern.event_queue" "File d'événements avec priorités : un seul son fort à la fois, les retours ne se marchent pas dessus."
                }
            }
            vfx = component "Effets visuels par le code" "Particules, shaders, flashs, secousses. Couleur = type, forme = zone. vfx/*.json peut surcharger." "Godot"
            audio = component "Audio" "Musiques (normal, boss, PV bas), bruitages, ambiance jamais muette." "Godot"
            dialogues = component "Dialogues et SMS" "Répliques normal / progrès / sain, SMS de Spam." "Godot"
            }

            sauvegarde = container "Sauvegarde" "État de partie seulement : IDs + valeurs. Numéro de version. Jamais de copie de définition." "JSON, user://"

            outils = container "Outils" "Hors du jeu. Lancés par Claude Code chaque nuit." "Python 3, Godot headless" {
            validateur = component "Validateur de données" "Schémas + références croisées + règles métier. Code 1 si erreur." "Python, jsonschema"
            simulateur = component "Simulateur de combats" "1 000 combats sans écran avec le vrai moteur de règles. Rapport TTK, durée, PV perdus, billets." "Godot --headless"
            tests = component "Tests automatiques" "Tests de chaque système sans écran." "GUT, Godot --headless"
            pipeline_sprite = component "Pipeline sprite" "Réduction, palette NF P 98-332, planche, fichier d'animation." "Python"
            pipeline_musique = component "Pipeline musique" "Boucle et volume." "Python"
            }
        }

        // Relations — contexte
        joueur -> scene_combat "Joue"
        joueur -> carte "Explore"
        joueur -> hub "Recrute et choisit le chapitre"
        hub -> progression "Commence un chapitre avec l'équipe choisie"
        createur -> ia_image "Envoie ses dessins"
        createur -> suno "Envoie ses mélodies"
        createur -> claude_code "Donne la tâche de la nuit"
        claude_code -> donnees "Écrit"
        claude_code -> validateur "Lance"
        claude_code -> simulateur "Lance"
        claude_code -> tests "Lance"
        ia_image -> pipeline_sprite "Poses"
        suno -> pipeline_musique "Morceaux"

        // Relations — moteur de règles
        registre -> donnees "Charge et vérifie"
        calc_stats -> registre "Lit les bases et balance.json"
        combat -> calc_stats "Demande les stats finales"
        combat -> effets "Résout chaque Commande"
        combat -> ia "Demande la Commande d'un ennemi"
        combat -> rng "Tire jauges de départ et cibles"
        effets -> rng "Tire variance, critique, chances"
        effets -> calc_stats "Ajoute et retire des modificateurs"
        combat -> bus "Émet les événements de combat"
        effets -> bus "Émet degats_infliges, statut_applique, faiblesse_touchee"
        secrets -> bus "Écoute les événements, émet secret_progres"
        progression -> etat "Met à jour mondes finis et techs"
        secrets -> etat "Met à jour compteurs et persos sains"
        economie -> etat "Met à jour billets et inventaire"
        etat -> sauvegarde "Écrit et lit"

        // Relations — présentation
        scene_combat -> combat "Envoie les Commandes du joueur"
        interface -> combat "Demande l'aperçu d'une Commande"
        carte -> progression "Signale chapitre fini, câble débranché, chemin pris"
        bus -> retours "Événements -> retours (file avec priorités)"
        bus -> dialogues "Événements -> répliques et SMS"
        retours -> vfx "Déclenche"
        retours -> audio "Déclenche"
        retours -> interface "Chiffres, textes, jauges"

        // Relations — outils
        validateur -> donnees "Vérifie"
        simulateur -> combat "Joue sans écran"
        tests -> regles "Teste"
        pipeline_sprite -> donnees "Planches et animations"
        pipeline_musique -> donnees "Boucles"
    }

    views {
        systemContext jeu "Contexte" {
            include *
            autolayout lr
        }
        container jeu "Conteneurs" {
            include *
            autolayout lr
        }
        component regles "MoteurDeRegles" {
            include *
            autolayout lr
        }
        component presentation "Presentation" {
            include *
            autolayout lr
        }
        component outils "Outils" {
            include *
            autolayout lr
        }
        styles {
            element "Person" {
                shape person
            }
            element "Externe" {
                background #999999
                color #ffffff
            }
            element "Feedback" {
                background #d9480f
                color #ffffff
            }
        }
        theme default
    }
}
