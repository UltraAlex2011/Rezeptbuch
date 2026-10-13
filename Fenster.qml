import QtQuick

// Grund fuer das eigene Fenster (fenster/shell.qml), wenn keine Shell das
// Programm aufnimmt: Glas-Farbe und Rundung der Shell, Innenabstand wie in
// der Notch.
Item {
    id: root
    readonly property alias ansicht: inhalt.item
    property string argument: ""
    // Wie in der Notch: programm.json "groesse" ist die ganze Flaeche
    readonly property var groesse: Stil.programm.groesse || [900, 620]

    Flaeche {
        anchors.fill: parent
        farbe: Stil.glass
        radius: Stil.panelRadius
    }

    Loader {
        id: inhalt
        anchors.fill: parent
        anchors.margins: Stil.sp(5)
        source: Stil.programm.ansicht || "Inhalt.qml"
        onLoaded: {
            item.argument = Qt.binding(() => root.argument);
            item.active = true;
        }
    }
}
