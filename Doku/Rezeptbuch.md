# Rezeptbuch

Eigenes Programm (Werkstatt-Vertrag), Ansicht `Inhalt.qml`, **ALT+O** (`programm.json`). In der A-Shell
erscheint es in der Notch im eingestellten Material, ohne Shell im eigenen Fenster (`./start.sh`).
Links die Rezeptliste, rechts das Rezept: Kennzahlen (kcal, Eiweiß, Ballaststoffe, Zeit), Zutaten mit
Portionen (+/−, 1–12), Zubereitung nach Abends/Morgens, alle Nährstoffe als Füllstand am Tagesbedarf,
„Gut zu wissen“. Größe: Einstellungen › Ansicht › Größe der Ansichten › Rezepte (`ansicht.rezepte`).

## Daten: `buch.json`
Kein Skript, keine Datenbank – QML liest die Datei direkt und lädt sie bei Änderung live neu.
Ist sie kaputt, bleibt der letzte gute Stand und die Ansicht nennt den Fehler.

- `naehrstoffe`: id, Name, Einheit, Gruppe, Tagesziel (`ziel`, DGE-Mittel Frau/Mann; Cholin EFSA).
  Ohne `ziel` erscheint ein Wert nur in der Textzeile (Fett, Kohlenhydrate, Zucker).
- `lebensmittel`: jedes Lebensmittel **einmal** je 100 g (BLS/USDA-Richtwerte). Niacin als
  Niacin-Äquivalent (Niacin + Tryptophan/60).
- `rezepte`: titel, art, kurz, zeit `[[wann, dauer]]`, portionen, zutaten
  `{lm, menge, einheit, text, anzeige?}`, schritte `{wann, text}`, hinweise `{titel, text}`.
  Summen rechnet die Ansicht selbst; Nährwerte immer je Portion, nur die Zutatenmengen wachsen.
  `anzeige` („1 Stück“) wird mit der Portionenzahl hochgezählt.

Neues Rezept: fehlende Lebensmittel unter `lebensmittel` ergänzen, Rezept an `rezepte` anhängen.

## Rechner: `optimieren.py`
Lineare Optimierung (eigener Zwei-Phasen-Simplex, nur Standardbibliothek): kleinste Kalorienmenge, bei der
jeder Nährstoff ≥ Anteil (Standard 40 %) seines Tagesziels erreicht; optional Euro-Gewicht.
`optimieren.py 0.4 150`. Kandidaten = buch.json + `KANDIDATEN` im Skript, Obergrenzen halten es essbar,
`OHNE` = was der User nicht isst. Nicht erreichbare Stoffe werden genannt.
Lebensmittel in buch.json tragen `preis` (Euro je 100 g) → Kachel „Kosten“. Zutaten mit `"optional": true`
zählen nicht in die Summen.

## Erstes Rezept: Sattmacher-Schüssel (13.10.2026)
Wunsch: wenig Kalorien, satt, billig, **jeder Nährstoff ≥ 40 %**, fruchtig. User mag **kein Eigelb, keine
Mango, keine Nüsse, kein Salz im Frühstück**. Optimum ohne Rundung 585 kcal; gerundet:
Magerquark 250 g, Milch 1,5 % 250 ml, Haferkleie 25 g, Weizenkeime 25 g, Lein 15 g, Cantaloupe 170 g,
Kiwi 75 g → **620 kcal, 54 g Eiweiß, 15 g Ballaststoffe, ≈ 2,16 €**. Engpässe: Selen, Vitamin E, Cholin,
Vitamin A (je 41–42 %). Unmöglich ohne Eigelb/Fisch/Salz: Vitamin D (1 %) und Jod (20 %) –
Vitamin-D-Tropfen als optionale Zutat, Jod über Jodsalz der anderen Mahlzeiten.

## Prüfen
Prüfstand ohne Shell: kleine Quickshell-Datei mit `PanelWindow` als Background-Layer auf DP-2 (echte GPU –
die Kantenmaske ist ein MultiEffect-Shader, offscreen bleibt die Detailspalte leer), lädt `Fenster.qml`
per `file://`, `grabToImage` auf ein Rechteck *mit* dunklem Grund (sonst wirkt alles blass). Kantenmaske braucht `maskThresholdMin: 0.5` – bei 0 wirkt die Maske gar nicht.
