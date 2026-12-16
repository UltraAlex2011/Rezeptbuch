# Rezeptbuch

Standalone program (Werkstatt contract), view `Inhalt.qml`, **ALT+O** (`programm.json`). In the A-Shell
it appears in the notch in the configured material, without a shell in its own window (`./start.sh`).
Recipe list on the left, the recipe on the right: key figures (kcal, protein, fiber, time), ingredients with
servings (+/−, 1–12), preparation split into evening/morning, every nutrient as a fill level of the daily
requirement, “Good to know”. Size: Settings › View › Size of views › Recipes (`ansicht.rezepte`).

## Data: `buch.json`
No script, no database – QML reads the file directly and reloads it live when it changes.
If it is broken, the last good state stays and the view names the error.

- `naehrstoffe`: id, name, unit, group, daily target (`ziel`, DGE average of women/men; choline EFSA).
  Without `ziel` a value only shows up in the text line (fat, carbohydrates, sugar).
- `lebensmittel`: every food **once** per 100 g (BLS/USDA reference values). Niacin as
  niacin equivalent (niacin + tryptophan/60).
- `rezepte`: titel, art, kurz, zeit `[[when, duration]]`, portionen, zutaten
  `{lm, menge, einheit, text, anzeige?}`, schritte `{wann, text}`, hinweise `{titel, text}`.
  The view computes the sums itself; nutrient values always per serving, only the ingredient amounts grow.
  `anzeige` (“1 piece”) is scaled with the number of servings.

New recipe: add missing foods under `lebensmittel`, append the recipe to `rezepte`.

## Calculator: `optimieren.py`
Linear optimization (its own two-phase simplex, standard library only): the smallest amount of calories at
which every nutrient reaches ≥ a share (default 40 %) of its daily target; optionally weighted by price.
`optimieren.py 0.4 150`. Candidates = buch.json + `KANDIDATEN` in the script, upper limits keep it edible,
`OHNE` = what the user doesn't eat. Nutrients that can't be reached are named.
Foods in buch.json carry `preis` (euro per 100 g) → “Cost” tile. Ingredients with `"optional": true`
don't count toward the sums.

## First recipe: Filling Bowl (13.10.2026)
Goal: few calories, filling, cheap, **every nutrient ≥ 40 %**, fruity. The user likes **no egg yolk, no
mango, no nuts, no salt at breakfast**. Optimum without rounding 585 kcal; rounded:
low-fat quark 250 g, milk 1.5 % 250 ml, oat bran 25 g, wheat germ 25 g, flax 15 g, cantaloupe 170 g,
kiwi 75 g → **620 kcal, 54 g protein, 15 g fiber, ≈ €2.16**. Bottlenecks: selenium, vitamin E, choline,
vitamin A (41–42 % each). Impossible without egg yolk/fish/salt: vitamin D (1 %) and iodine (20 %) –
vitamin D drops as an optional ingredient, iodine via iodized salt in the other meals.

## Testing
Test bench without a shell: a small Quickshell file with a `PanelWindow` as a background layer on DP-2 (real GPU –
the edge mask is a MultiEffect shader, offscreen the detail column stays empty), loads `Fenster.qml`
via `file://`, `grabToImage` on a rectangle *with* a dark background (otherwise everything looks pale). The edge mask needs `maskThresholdMin: 0.5` – at 0 the mask has no effect at all.
