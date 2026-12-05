"""Simulation ATB — Urban Gnosis, phase 1 (blocs A + B proposés).
Usage : python3 simuler_combat.py
"""
import random, statistics as st

BAL = dict(k_def=50, atb_gain=5, var=(0.9, 1.1), crit=(0.05, 1.5),
           croiss_equipe=0.25, croiss_ennemi=0.20, anim_s=1.2)

HEROS = {  # base monde 0
    "red":    dict(pv=120, pt=30, att=12, mag=12, df=10, vit=10),
    "recrue": dict(pv=110, pt=34, att=11, mag=13, df=9,  vit=9),
}
ENNEMIS = {
    "commun": dict(pv=34, att=14, mag=10, df=8,  vit=8,  billets=5),
    "rapide": dict(pv=22, att=12, mag=9,  df=4,  vit=14, billets=4),
    "lourd":  dict(pv=60, att=18, mag=8,  df=25, vit=5,  billets=8),
    "boss":   dict(pv=440, att=17, mag=14, df=15, vit=9, billets=40),  # PV x (héros / 3)
}

def mk(base, m, croiss, nom):
    f = 1 + croiss * m
    u = {k: (round(v * f) if k not in ("vit", "billets") else v) for k, v in base.items()}
    u.update(nom=nom, pv_max=u["pv"], pt_max=u.get("pt", 0), jauge=0.0, tours=0)
    return u

def degats(puis, stat, df):
    d = puis * stat * BAL["k_def"] / (BAL["k_def"] + df) * random.uniform(*BAL["var"])
    if random.random() < BAL["crit"][0]:
        d *= BAL["crit"][1]
    return max(1, round(d))

def combat(m, n_heros, groupe):
    heros = [mk(HEROS["red"], m, BAL["croiss_equipe"], "red")] + \
            [mk(HEROS["recrue"], m, BAL["croiss_equipe"], f"r{i}") for i in range(n_heros - 1)]
    enn = [mk(ENNEMIS[g], m, BAL["croiss_ennemi"], g) for g in groupe]
    for u in heros + enn:
        u["jauge"] = u["vit"] * 3 + random.uniform(0, 20)
    t, actions = 0.0, 0
    while any(h["pv"] > 0 for h in heros) and any(e["pv"] > 0 for e in enn):
        vivants = [u for u in heros + enn if u["pv"] > 0]
        # prochain à 100
        dt = min((100 - u["jauge"]) / (u["vit"] * BAL["atb_gain"]) for u in vivants)
        dt = max(dt, 0)
        for u in vivants:
            u["jauge"] += u["vit"] * BAL["atb_gain"] * dt
        t += dt
        u = max(vivants, key=lambda x: x["jauge"])
        u["jauge"], u["tours"] = 0, u["tours"] + 1
        actions += 1
        if u in heros:
            cibles = [e for e in enn if e["pv"] > 0]
            c = min(cibles, key=lambda e: e["pv"])  # finit le plus faible
            if u["pt"] >= 3 and u["tours"] % 2 == 0:  # tech rang 1 : 1,5 / 3 PT
                u["pt"] -= 3
                c["pv"] -= degats(1.5, u["mag"], c["df"])
            else:
                c["pv"] -= degats(1.0, u["att"], c["df"])
        else:
            c = random.choice([h for h in heros if h["pv"] > 0])
            c["pv"] -= degats(1.0, u["att"], c["df"])
    win = any(h["pv"] > 0 for h in heros)
    pv_tot = sum(h["pv_max"] for h in heros)
    perdu = sum(h["pv_max"] - max(0, h["pv"]) for h in heros) / pv_tot
    tours_h = st.mean(h["tours"] for h in heros)
    duree = t + actions * BAL["anim_s"]
    billets = sum(ENNEMIS[g]["billets"] for g in groupe)
    return win, tours_h, duree, perdu, billets

def rapport(nom, m, n, groupe, n_sim=1000):
    r = [combat(m, n, groupe) for _ in range(n_sim)]
    w = [x for x in r if x[0]]
    print(f"{nom:<28} victoire {len(w)/n_sim:6.1%} | tours/héros {st.mean(x[1] for x in r):4.1f}"
          f" | durée {st.mean(x[2] for x in r):5.0f} s | PV perdus {st.mean(x[3] for x in r):5.1%}"
          f" | billets {r[0][4]}")

if __name__ == "__main__":
    random.seed(1)
    G = ["commun", "rapide", "lourd"]
    rapport("Ch.1 normal (m=0, 2 héros)", 0, 2, G)
    rapport("Ch.3 normal (m=2, 3 héros)", 2, 3, G)
    rapport("Ch.8 normal (m=7, 3 héros)", 7, 3, G)
    rapport("Ch.1 boss (m=0, 2 héros)", 0, 2, ["boss"])
    rapport("Ch.3 boss (m=2, 3 héros)", 2, 3, ["boss"])
    rapport("Ch.8 boss (m=7, 3 héros)", 7, 3, ["boss"])
