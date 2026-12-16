import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io

// Rezeptbuch (ALT+O): recipes with ingredients, preparation and every
// nutrient per serving. Data: rezepte/buch.json - foods are listed there
// once per 100 g, this view computes the sums itself.
Item {
    id: root

    property bool active: false
    property bool eingebettet: false
    property string argument: ""
    readonly property string titel: "Rezeptbuch"
    signal closeRequested()

    property var buch: ({ naehrstoffe: [], lebensmittel: {}, rezepte: [] })
    property string fehler: ""
    property int auswahl: 0
    property int portionen: 1

    readonly property var rezepte: buch.rezepte || []
    readonly property var rezept: rezepte.length > 0 ? rezepte[Math.min(auswahl, rezepte.length - 1)] : null
    // Nutrient values always per serving, only the ingredients grow
    readonly property var summe: rechne(rezept, 1)
    readonly property var gruppen: ["Fatty acids", "Vitamins", "Minerals"]
    readonly property var numberLocale: Qt.locale("en_US")

    onActiveChanged: if (active) fokus.forceActiveFocus()
    onRezeptChanged: {
        portionen = rezept ? (rezept.portionen || 1) : 1;
        flick.nachOben();
    }

    FileView {
        path: Stil.ordner + "/buch.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.buch = JSON.parse(text());
                root.fehler = "";
            } catch (e) {
                // keep the last good state, name the error
                root.fehler = "buch.json is not readable: " + e.message;
            }
        }
        onLoadFailed: root.fehler = "buch.json is missing"
    }

    // Nutrient sums for n servings; "optional" ingredients don't count,
    // otherwise the recipe would look better without them than it is.
    // The price (euro per 100 g) runs along as its own value "preis".
    function rechne(r, n) {
        const s = {};
        if (!r)
            return s;
        const lm = buch.lebensmittel || {};
        for (const z of r.zutaten) {
            if (z.optional)
                continue;
            const l = lm[z.lm] || {};
            const w = l.je100 || {};
            const f = z.menge * n / (r.portionen || 1) / 100;
            for (const k in w)
                s[k] = (s[k] || 0) + w[k] * f;
            if (l.preis)
                s.preis = (s.preis || 0) + l.preis * f;
        }
        return s;
    }

    function zahl(v) {
        const d = v >= 100 ? 0 : v >= 10 ? 1 : v >= 1 ? 1 : 2;
        let t = Number(v).toLocaleString(numberLocale, "f", d);
        return d > 0 ? t.replace(/\.0+$/, "") : t;
    }

    // 0.5 -> "½", 1.5 -> "1½"
    function bruch(k) {
        const ganz = Math.floor(k);
        const rest = k - ganz;
        if (Math.abs(rest - 0.5) < 0.01)
            return (ganz > 0 ? ganz : "") + "½";
        return zahl(k);
    }

    readonly property var mehrzahl: ({ "pinch": "pinches", "glass": "glasses", "slice": "slices", "piece": "pieces", "tub": "tubs" })

    // "1 piece" -> "2 pieces", "1½ tbsp" -> "3 tbsp" for two servings
    function anzeige(z) {
        const n = portionen / (rezept.portionen || 1);
        const menge = zahl(z.menge * n) + " " + z.einheit;
        if (!z.anzeige)
            return { haupt: menge, neben: "" };
        const m = z.anzeige.match(/^(\d*½|\d+)\s*(.*)$/);
        if (!m)
            return { haupt: z.anzeige, neben: menge };
        const k = (m[1].endsWith("½") ? (parseInt(m[1]) || 0) + 0.5 : parseInt(m[1])) * n;
        const wort = k > 1 ? (mehrzahl[m[2]] || m[2]) : m[2];
        return { haupt: bruch(k) + " " + wort, neben: z.einheit === "g" && z.menge < 1 ? "" : menge };
    }

    function stoffe(gruppe) {
        return (buch.naehrstoffe || []).filter(n => n.gruppe === gruppe);
    }
    function stoff(id) {
        return (buch.naehrstoffe || []).find(n => n.id === id) || { name: id, einheit: "" };
    }

    function wechsle(d) {
        if (rezepte.length > 0)
            auswahl = (auswahl + d + rezepte.length) % rezepte.length;
    }

    Item {
        id: fokus
        focus: true
        Keys.onEscapePressed: root.closeRequested()
        Keys.onUpPressed: flick.rolle(-90)
        Keys.onDownPressed: flick.rolle(90)
        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Tab: root.wechsle(1); break;
            case Qt.Key_Backtab: root.wechsle(-1); break;
            case Qt.Key_Plus: root.portionen = Math.min(12, root.portionen + 1); break;
            case Qt.Key_Minus: root.portionen = Math.max(1, root.portionen - 1); break;
            case Qt.Key_PageDown: flick.rolle(flick.height * 0.85); break;
            case Qt.Key_PageUp: flick.rolle(-flick.height * 0.85); break;
            default: return;
            }
            event.accepted = true;
        }
    }

    Kopf {
        id: header
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        titel: "Recipes"
        untertitel: root.rezepte.length + (root.rezepte.length === 1 ? " recipe" : " recipes")
        tasten: [["Tab", "recipe"], ["+ −", "servings"], ["↑↓", "scroll"], ["Esc", "close"]]
    }

    // =================================================================
    // Recipe list
    // =================================================================
    ListView {
        id: liste
        anchors.top: header.bottom
        anchors.topMargin: 16
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        width: 200
        spacing: 4
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.rezepte
        currentIndex: root.auswahl
        highlightFollowsCurrentItem: false

        highlight: Flaeche {
            width: liste.width
            height: liste.currentItem ? liste.currentItem.height : 0
            y: liste.currentItem ? liste.currentItem.y : 0
            radius: Stil.r(14)
            farbe: Stil.alpha(Stil.accent, 0.16)
            Behavior on y { Feder {} }
        }

        delegate: Item {
            id: eintrag
            required property var modelData
            required property int index
            width: liste.width
            height: 58

            Flaeche {
                anchors.fill: parent
                radius: Stil.r(14)
                farbe: Stil.fill(0.06)
                opacity: maus.containsMouse && eintrag.index !== root.auswahl ? 1 : 0
                Behavior on opacity { Anim { ms: 140 } }
            }

            Column {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 28
                spacing: 2

                Schrift {
                    width: parent.width
                    elide: Text.ElideRight
                    text: eintrag.modelData.titel
                    font.pixelSize: Stil.fs(13)
                    font.weight: Font.DemiBold
                    color: eintrag.index === root.auswahl ? Stil.accent : Stil.text
                }
                Schrift {
                    width: parent.width
                    elide: Text.ElideRight
                    text: eintrag.modelData.art + " · "
                        + root.zahl(root.rechne(eintrag.modelData, 1).kcal || 0) + " kcal"
                    font.pixelSize: Stil.fs(11)
                    font.features: { "tnum": 1 }
                    color: Stil.textMuted
                }
            }

            MouseArea {
                id: maus
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.auswahl = eintrag.index;
                    fokus.forceActiveFocus();
                }
            }
        }
    }

    // =================================================================
    // Empty / error
    // =================================================================
    Column {
        anchors.centerIn: flick
        spacing: 10
        visible: !root.rezept

        Symbol {
            anchors.horizontalCenter: parent.horizontalCenter
            art: root.fehler ? "warnung" : "schale"
            size: 42
            staerke: 1.6
            color: Stil.accent
            opacity: 0.85
        }
        Schrift {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.fehler ? "The recipe book can't be opened" : "The book is empty for now"
            font.pixelSize: Stil.fs(15)
            font.bold: true
            color: Stil.text
        }
        Schrift {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.fehler || "New recipes go into rezepte/buch.json"
            font.pixelSize: Stil.fs(12)
            color: Stil.textMuted
        }
    }

    // =================================================================
    // Recipe
    // =================================================================
    Rollen {
        id: flick
        anchors.top: header.bottom
        anchors.topMargin: 16
        anchors.left: liste.right
        anchors.leftMargin: 24
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        contentWidth: width
        contentHeight: inhalt.height
        visible: !!root.rezept

        // content cut off at either edge fades out softly
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: kantenMaske
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        Column {
            id: inhalt
            width: flick.width
            spacing: 26
            bottomPadding: 12

            // ---- Title ----
            Column {
                width: parent.width
                spacing: 8

                Schrift {
                    text: root.rezept ? root.rezept.art.toUpperCase() : ""
                    font.pixelSize: Stil.fs(11)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.2
                    color: Stil.accent
                }
                Schrift {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: root.rezept ? root.rezept.titel : ""
                    font.pixelSize: Stil.fs(26)
                    font.weight: Font.Bold
                    color: Stil.text
                }
                Schrift {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    lineHeight: 1.15
                    text: root.rezept ? root.rezept.kurz : ""
                    font.pixelSize: Stil.fs(13)
                    color: Stil.textMuted
                }
            }

            // ---- Key figures ----
            Row {
                id: kennzahlen
                width: parent.width
                spacing: 10
                readonly property real kachel: (width - spacing * (kacheln.count - 1)) / Math.max(1, kacheln.count)

                Repeater {
                    id: kacheln
                    model: root.rezept ? [
                        { wert: Math.round(root.summe.kcal || 0), einheit: "kcal", text: "Energy" },
                        { wert: Math.round(root.summe.prot || 0), einheit: "g", text: "Protein" },
                        { wert: Math.round(root.summe.bal || 0), einheit: "g", text: "Fiber" },
                        root.summe.preis ? { wert: Number(root.summe.preis).toLocaleString(root.numberLocale, "f", 2), einheit: "€", text: "Cost, roughly" } : null,
                        { wert: root.rezept.zeit.map(z => z[1].replace(" min", "")).join(" + "), einheit: "min",
                          text: root.rezept.zeit.map(z => z[0]).join(" + ") }
                    ].filter(k => k) : []

                    delegate: Item {
                        required property var modelData
                        width: kennzahlen.kachel
                        height: 76

                        Flaeche {
                            anchors.fill: parent
                            radius: Stil.r(16)
                            farbe: Stil.fill(0.05)
                        }
                        Column {
                            x: 16
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4
                            Row {
                                spacing: 4
                                Schrift {
                                    id: wertText
                                    text: modelData.wert
                                    font.pixelSize: Stil.fs(24)
                                    font.weight: Font.Bold
                                    font.features: { "tnum": 1 }
                                    color: Stil.text
                                }
                                Schrift {
                                    anchors.baseline: wertText.baseline
                                    text: modelData.einheit
                                    font.pixelSize: Stil.fs(12)
                                    color: Stil.textMuted
                                }
                            }
                            Schrift {
                                text: modelData.text
                                font.pixelSize: Stil.fs(11)
                                color: Stil.textMuted
                            }
                        }
                    }
                }
            }

            // ---- Ingredients | preparation ----
            Row {
                id: zweiSpalten
                width: parent.width
                spacing: 32
                readonly property real links: Math.round(width * 0.42)

                Column {
                    width: zweiSpalten.links
                    spacing: 12

                    Item {
                        width: parent.width
                        height: 28
                        Abschnitt {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Ingredients"
                        }
                        Row {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Stufe { zeichen: "−"; aktiv: root.portionen > 1; onGedrueckt: { root.portionen--; fokus.forceActiveFocus(); } }
                            Schrift {
                                width: 74
                                anchors.verticalCenter: parent.verticalCenter
                                horizontalAlignment: Text.AlignHCenter
                                text: root.portionen + (root.portionen === 1 ? " serving" : " servings")
                                font.pixelSize: Stil.fs(11)
                                font.features: { "tnum": 1 }
                                color: Stil.text
                            }
                            Stufe { zeichen: "+"; aktiv: root.portionen < 12; onGedrueckt: { root.portionen++; fokus.forceActiveFocus(); } }
                        }
                    }

                    Repeater {
                        model: root.rezept ? root.rezept.zutaten : []
                        delegate: Item {
                            id: zutat
                            required property var modelData
                            readonly property var a: root.anzeige(modelData)
                            width: parent.width
                            height: Math.max(name.implicitHeight, menge.implicitHeight) + 2

                            Column {
                                id: menge
                                width: 74
                                Schrift {
                                    width: parent.width
                                    text: zutat.a.haupt
                                    font.pixelSize: Stil.fs(13)
                                    font.weight: Font.DemiBold
                                    font.features: { "tnum": 1 }
                                    color: Stil.accent
                                }
                                Schrift {
                                    width: parent.width
                                    visible: zutat.a.neben !== ""
                                    text: zutat.a.neben
                                    font.pixelSize: Stil.fs(10)
                                    font.features: { "tnum": 1 }
                                    color: Stil.textMuted
                                }
                            }
                            Schrift {
                                id: name
                                x: 84
                                width: parent.width - x
                                wrapMode: Text.WordWrap
                                text: zutat.modelData.text + (zutat.modelData.optional ? "  ·  optional" : "")
                                font.pixelSize: Stil.fs(13)
                                color: Stil.text
                            }
                        }
                    }
                }

                Column {
                    width: zweiSpalten.width - zweiSpalten.links - zweiSpalten.spacing
                    spacing: 12

                    Item {
                        width: parent.width
                        height: 28
                        Abschnitt { anchors.verticalCenter: parent.verticalCenter; text: "Preparation" }
                    }

                    Repeater {
                        model: root.rezept ? root.rezept.schritte : []
                        delegate: Column {
                            id: schritt
                            required property var modelData
                            required property int index
                            readonly property bool neueZeit: index === 0
                                || root.rezept.schritte[index - 1].wann !== modelData.wann
                            width: parent.width
                            spacing: 6

                            Schrift {
                                visible: schritt.neueZeit && !!schritt.modelData.wann
                                topPadding: schritt.index > 0 ? 6 : 0
                                text: schritt.modelData.wann || ""
                                font.pixelSize: Stil.fs(11)
                                font.weight: Font.DemiBold
                                color: Stil.textMuted
                            }
                            Item {
                                width: parent.width
                                height: Math.max(22, schrittText.implicitHeight)

                                Rectangle {
                                    width: 22
                                    height: 22
                                    radius: 11
                                    antialiasing: true
                                    color: Stil.alpha(Stil.accent, 0.18)
                                    Schrift {
                                        anchors.centerIn: parent
                                        text: schritt.index + 1
                                        font.pixelSize: Stil.fs(11)
                                        font.weight: Font.Bold
                                        color: Stil.accent
                                    }
                                }
                                Schrift {
                                    id: schrittText
                                    x: 34
                                    y: 2
                                    width: parent.width - x
                                    wrapMode: Text.WordWrap
                                    lineHeight: 1.15
                                    text: schritt.modelData.text
                                    font.pixelSize: Stil.fs(13)
                                    color: Stil.text
                                }
                            }
                        }
                    }
                }
            }

            // ---- Nutrients ----
            Column {
                width: parent.width
                spacing: 14

                Row {
                    spacing: 10
                    Abschnitt { id: nTitel; text: "Nutrients" }
                    Schrift {
                        anchors.baseline: nTitel.baseline
                        text: "Share of daily requirement, per serving"
                        font.pixelSize: Stil.fs(11)
                        color: Stil.textMuted
                    }
                }

                // Fat, carbohydrates, sugar without a daily target: one quiet line
                Schrift {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    font.pixelSize: Stil.fs(12)
                    font.features: { "tnum": 1 }
                    color: Stil.textMuted
                    text: ["fett", "kh", "zucker", "na"].map(id => {
                        const s = root.stoff(id);
                        return s.name + " " + root.zahl(root.summe[id] || 0) + " " + s.einheit;
                    }).join("   ·   ")
                }

                Repeater {
                    model: root.gruppen
                    delegate: Column {
                        id: gruppe
                        required property string modelData
                        readonly property var liste: root.stoffe(modelData).filter(s => s.ziel && s.id !== "na")
                        width: parent.width
                        spacing: 8
                        topPadding: 4

                        Schrift {
                            text: gruppe.modelData
                            font.pixelSize: Stil.fs(11)
                            font.weight: Font.DemiBold
                            color: Stil.textMuted
                        }

                        Grid {
                            id: raster
                            width: parent.width
                            columns: 2
                            columnSpacing: 28
                            rowSpacing: 7
                            readonly property real spalte: (width - columnSpacing) / 2

                            Repeater {
                                model: gruppe.liste
                                delegate: Balken {
                                    width: raster.spalte
                                    name: modelData.name
                                    anteil: (root.summe[modelData.id] || 0) / modelData.ziel
                                    zeile: root.zahl(root.summe[modelData.id] || 0) + " " + modelData.einheit
                                }
                            }
                        }
                    }
                }
            }

            // ---- Good to know ----
            Column {
                width: parent.width
                spacing: 16
                visible: !!root.rezept && (root.rezept.hinweise || []).length > 0

                Abschnitt { text: "Good to know" }

                Repeater {
                    model: root.rezept ? root.rezept.hinweise : []
                    delegate: Column {
                        required property var modelData
                        width: parent.width
                        spacing: 4
                        Schrift {
                            text: modelData.titel
                            font.pixelSize: Stil.fs(13)
                            font.weight: Font.DemiBold
                            color: Stil.text
                        }
                        Schrift {
                            width: parent.width
                            wrapMode: Text.WordWrap
                            lineHeight: 1.18
                            text: modelData.text
                            font.pixelSize: Stil.fs(12)
                            color: Stil.textMuted
                        }
                    }
                }
            }

            Schrift {
                width: parent.width
                wrapMode: Text.WordWrap
                text: root.buch.quelle || ""
                font.pixelSize: Stil.fs(10)
                color: Stil.textMuted
                opacity: 0.75
            }
        }
    }

    Item {
        id: kantenMaske
        x: flick.x
        y: flick.y
        width: flick.width
        height: flick.height
        visible: false
        layer.enabled: true

        readonly property real oben: Math.min(1, flick.contentY / 24) * 22
        readonly property real unten: Math.min(1, (flick.maxY - flick.contentY) / 24) * 28

        Rectangle {
            width: parent.width
            height: parent.height
            gradient: Gradient {
                GradientStop { position: 0; color: kantenMaske.oben > 0 ? "transparent" : "white" }
                GradientStop { position: Math.max(0.0001, kantenMaske.oben / kantenMaske.height); color: "white" }
                GradientStop { position: Math.min(0.9999, 1 - kantenMaske.unten / kantenMaske.height); color: "white" }
                GradientStop { position: 1; color: kantenMaske.unten > 0 ? "transparent" : "white" }
            }
        }
    }

    // =================================================================
    // Building blocks
    // =================================================================
    component Abschnitt: Schrift {
        font.pixelSize: Stil.fs(15)
        font.weight: Font.DemiBold
        color: Stil.text
    }

    component Stufe: Item {
        id: stufe
        property string zeichen
        property bool aktiv: true
        signal gedrueckt()
        width: 28
        height: 28
        opacity: aktiv ? 1 : 0.35
        scale: stufeMaus.pressed && aktiv ? 0.92 : 1
        Behavior on scale { Feder { art: Stil.tippen; fein: true } }
        Behavior on opacity { Anim { ms: 140 } }

        Flaeche {
            anchors.fill: parent
            radius: Stil.r(14)
            farbe: stufeMaus.containsMouse && stufe.aktiv ? Stil.fill(0.12) : Stil.fill(0.06)
        }
        Schrift {
            anchors.centerIn: parent
            text: stufe.zeichen
            font.pixelSize: Stil.fs(15)
            font.weight: Font.DemiBold
            color: Stil.text
        }
        MouseArea {
            id: stufeMaus
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: stufe.aktiv ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (stufe.aktiv) stufe.gedrueckt()
        }
    }

    // One nutrient line: name, fill level, amount and share
    component Balken: Item {
        id: balken
        property string name
        property string zeile
        property real anteil: 0
        height: 20

        Schrift {
            id: bName
            width: 112
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: balken.name
            font.pixelSize: Stil.fs(12)
            color: Stil.text
        }
        Schrift {
            id: bWert
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 108
            horizontalAlignment: Text.AlignRight
            textFormat: Text.StyledText
            text: balken.zeile + "  <b>" + Math.round(balken.anteil * 100) + " %</b>"
            font.pixelSize: Stil.fs(11)
            font.features: { "tnum": 1 }
            color: Stil.textMuted
        }
        Item {
            id: rinne
            anchors.left: bName.right
            anchors.leftMargin: 8
            anchors.right: bWert.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            height: 6

            Flaeche {
                anchors.fill: parent
                radius: 3
                farbe: Stil.fill(0.07)
            }
            Flaeche {
                height: parent.height
                width: Math.max(height, parent.width * Math.min(1, balken.anteil))
                radius: 3
                farbe: Stil.accent
                opacity: balken.anteil > 0 ? 1 : 0
                Behavior on width { Feder { art: Stil.form } }
            }
        }
    }
}
