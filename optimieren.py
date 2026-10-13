#!/usr/bin/env python3
# Rechner hinter den Rezepten: sucht per linearer Optimierung die Mischung
# mit den wenigsten Kalorien, bei der jeder Naehrstoff mindestens ANTEIL des
# Tagesziels aus buch.json erreicht. Nur Standardbibliothek.
#   optimieren.py [anteil=0.4] [euro_gewicht=0]
# Kandidaten = Lebensmittel aus buch.json plus KANDIDATEN unten; Obergrenzen
# (Gramm) halten das Ergebnis essbar. Nicht erreichbare Stoffe werden
# genannt und ausgelassen. Ergebnis von Hand auf Kuechenmengen runden und in
# buch.json eintragen - die Ansicht rechnet dann selbst nach.
import json, os, sys
def simplex(c, A, b, kinds):
    # min c x, A x (kinds: '>=','<=','=') b, x>=0
    m=len(A); n=len(c)
    rows=[]; rhs=[]
    for a,bb,k in zip(A,b,kinds):
        a=list(a); 
        if bb<0: a=[-v for v in a]; bb=-bb; k={'>=':'<=','<=':'>=','=':'='}[k]
        rows.append((a,k)); rhs.append(bb)
    ns=sum(1 for _,k in rows if k!='=')
    N=n+ns+m
    T=[]; si=n; basis=[]
    for i,(a,k) in enumerate(rows):
        r=a+[0.0]*(ns+m)+[rhs[i]]
        if k=='>=': r[si]=-1; si+=1
        elif k=='<=': r[si]=1; si+=1
        r[n+ns+i]=1; basis.append(n+ns+i); T.append(r)
    def run(cost, allowed):
        while True:
            z=[cost[j]-sum(cost[basis[i]]*T[i][j] for i in range(m)) for j in range(N)]
            e=next((j for j in range(N) if j in allowed and z[j]< -1e-9),None)
            if e is None: return
            best=None
            for i in range(m):
                if T[i][e]>1e-9:
                    q=T[i][-1]/T[i][e]
                    if best is None or q<best[0]-1e-12 or (abs(q-best[0])<1e-12 and basis[i]<basis[best[1]]): best=(q,i)
            if best is None: raise Exception("unbeschraenkt")
            p=best[1]; pv=T[p][e]; T[p]=[v/pv for v in T[p]]
            for i in range(m):
                if i!=p and abs(T[i][e])>1e-12:
                    f=T[i][e]; T[i]=[vi-f*vp for vi,vp in zip(T[i],T[p])]
            basis[p]=e
    run([0]*(n+ns)+[1]*m, set(range(N)))
    if sum(T[i][-1] for i in range(m) if basis[i]>=n+ns)>1e-6: return None
    run(list(c)+[0]*(ns+m), set(range(n+ns)))
    x=[0.0]*n
    for i in range(m):
        if basis[i]<n: x[basis[i]]=T[i][-1]
    return x

# Weitere Kandidaten je 100 g (BLS/USDA), Preis in Euro je 100 g
KANDIDATEN = {
    "hafer": {"preis": 0.2, "je100": {"kcal": 379, "prot": 13.2, "fett": 6.5, "kh": 58, "zucker": 1, "bal": 10.1, "ala": 0.1, "la": 2.4, "ca": 52, "p": 410, "mg": 138, "k": 362, "na": 6, "fe": 4.3, "zn": 3.6, "cu": 0.39, "mn": 3.6, "se": 6, "i": 1, "vE": 0.4, "vK": 2, "b1": 0.46, "b2": 0.16, "b3": 4.1, "b5": 1.1, "b6": 0.1, "b7": 20, "b9": 32, "chol": 40}},
    "banane": {"preis": 0.18, "je100": {"kcal": 89, "prot": 1.1, "fett": 0.3, "kh": 20.2, "zucker": 12.2, "bal": 2.6, "ca": 5, "p": 22, "mg": 27, "k": 358, "na": 1, "fe": 0.26, "zn": 0.15, "cu": 0.08, "mn": 0.27, "se": 1, "vA": 3, "vE": 0.1, "vK": 0.5, "b1": 0.03, "b2": 0.07, "b3": 0.8, "b5": 0.33, "b6": 0.37, "b7": 2.6, "b9": 20, "vC": 8.7, "chol": 9.8}},
    "himbeeren": {"preis": 0.5, "je100": {"kcal": 52, "prot": 1.2, "fett": 0.65, "kh": 5.4, "zucker": 4.4, "bal": 6.5, "ala": 0.13, "la": 0.25, "ca": 25, "p": 29, "mg": 22, "k": 151, "na": 1, "fe": 0.69, "zn": 0.42, "cu": 0.09, "mn": 0.67, "se": 0.2, "vA": 2, "vE": 0.87, "vK": 7.8, "b1": 0.03, "b2": 0.04, "b3": 0.7, "b5": 0.33, "b6": 0.06, "b7": 1.9, "b9": 21, "vC": 26.2, "chol": 12.3}},
    "heidelbeeren": {"preis": 0.7, "je100": {"kcal": 57, "prot": 0.74, "fett": 0.33, "kh": 12.1, "zucker": 10, "bal": 2.4, "ca": 6, "p": 12, "mg": 6, "k": 77, "fe": 0.28, "zn": 0.16, "cu": 0.06, "mn": 0.34, "se": 0.1, "vA": 3, "vE": 0.57, "vK": 19.3, "b1": 0.04, "b2": 0.04, "b3": 0.42, "b5": 0.12, "b6": 0.05, "b9": 6, "vC": 9.7, "chol": 6}},
    "kakao": {"preis": 1.0, "je100": {"kcal": 228, "prot": 19.6, "fett": 13.7, "kh": 25, "zucker": 1.75, "bal": 37, "ca": 128, "p": 734, "mg": 499, "k": 1524, "na": 21, "fe": 13.86, "zn": 6.81, "cu": 3.79, "mn": 3.84, "se": 14.3, "vE": 0.1, "vK": 2.5, "b1": 0.08, "b2": 0.24, "b3": 7, "b5": 0.25, "b6": 0.12, "b9": 32, "chol": 12}},
    "chia": {"preis": 0.8, "je100": {"kcal": 486, "prot": 16.5, "fett": 30.7, "kh": 7.7, "zucker": 0, "bal": 34.4, "ala": 17.8, "la": 5.8, "ca": 631, "p": 860, "mg": 335, "k": 407, "na": 16, "fe": 7.7, "zn": 4.6, "cu": 0.92, "mn": 2.72, "se": 10, "vE": 0.5, "b1": 0.62, "b2": 0.17, "b3": 8.8, "b9": 49, "chol": 20}},
    "orange": {"preis": 0.25, "je100": {"kcal": 47, "prot": 0.94, "fett": 0.12, "kh": 9.4, "zucker": 9.4, "bal": 2.4, "ca": 40, "p": 14, "mg": 10, "k": 181, "fe": 0.1, "zn": 0.07, "cu": 0.045, "mn": 0.025, "se": 0.5, "vA": 11, "vE": 0.18, "b1": 0.087, "b2": 0.04, "b3": 0.4, "b5": 0.25, "b6": 0.06, "b9": 30, "vC": 53.2, "chol": 8.4}},
    "eiklar": {"preis": 0.45, "je100": {"kcal": 52, "prot": 10.9, "fett": 0.17, "kh": 0.73, "zucker": 0.71, "ca": 7, "p": 15, "mg": 11, "k": 163, "na": 166, "fe": 0.08, "zn": 0.03, "cu": 0.02, "mn": 0.01, "se": 20, "i": 3, "b1": 0.004, "b2": 0.44, "b3": 2.2, "b5": 0.19, "b6": 0.005, "b7": 7, "b9": 4, "b12": 0.09, "chol": 1.1}},
    "sonnenblume": {"preis": 0.55, "je100": {"kcal": 584, "prot": 20.8, "fett": 51.5, "la": 23, "ala": 0.06, "kh": 11.4, "zucker": 2.6, "bal": 8.6, "ca": 78, "p": 660, "mg": 325, "k": 645, "na": 9, "fe": 5.25, "zn": 5, "cu": 1.8, "mn": 1.95, "se": 25, "vE": 35.2, "b1": 1.48, "b2": 0.36, "b3": 14, "b5": 1.13, "b6": 1.35, "b9": 227, "chol": 55}},
}
OBERGRENZE = {"quark": 250, "milch": 250, "lein": 15, "kiwi": 150, "melone": 250, "haferkleie": 40,
              "weizenkeime": 25, "hafer": 60, "banane": 120, "himbeeren": 150, "heidelbeeren": 150,
              "kakao": 10, "chia": 15, "orange": 200, "eiklar": 100, "sonnenblume": 15}
# was der User nicht isst, bleibt draussen
OHNE = {"eiklar", "sonnenblume", "vitd"}


def main():
    anteil = float(sys.argv[1]) if len(sys.argv) > 1 else 0.4
    euro = float(sys.argv[2]) if len(sys.argv) > 2 else 0
    hier = os.path.dirname(os.path.abspath(__file__))
    buch = json.load(open(os.path.join(hier, "buch.json")))
    lm = {k: v for k, v in buch["lebensmittel"].items()}
    lm.update(KANDIDATEN)
    essen = [k for k in lm if k in OBERGRENZE and k not in OHNE]
    ziel = {n["id"]: n["ziel"] for n in buch["naehrstoffe"] if n.get("ziel") and n["id"] != "na"}
    w = lambda f, k: lm[f]["je100"].get(k, 0)
    offen = [k for k in ziel if sum(w(f, k) * OBERGRENZE[f] / 100 for f in essen) < anteil * ziel[k]]
    for k in offen:
        print(f"nicht erreichbar: {k}")
    A, b, art = [], [], []
    for k in ziel:
        if k not in offen:
            A.append([w(f, k) for f in essen]); b.append(anteil * ziel[k]); art.append(">=")
    for i, f in enumerate(essen):
        z = [0] * len(essen); z[i] = 1
        A.append(z); b.append(OBERGRENZE[f] / 100); art.append("<=")
    x = simplex([w(f, "kcal") + euro * lm[f].get("preis", 0) for f in essen], A, b, art)
    if x is None:
        sys.exit("keine Loesung")
    for f, v in zip(essen, x):
        if v > 1e-4:
            print(f"{f:12} {v * 100:6.0f} g")
    print(f"{sum(w(f, 'kcal') * v for f, v in zip(essen, x)):.0f} kcal, "
          f"{sum(lm[f].get('preis', 0) * v for f, v in zip(essen, x)):.2f} Euro")


main()
