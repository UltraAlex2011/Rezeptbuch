import QtQuick
import QtQuick.Shapes

// Eigene Strich-Symbole des Rezeptbuchs im 24er-Raster, auf "size" skaliert.
Item {
    id: root
    property string art: "schale"
    property real size: 24
    property color color: Stil.text
    property real staerke: 1.9   // Strichstaerke im 24er-Raster

    readonly property var pfade: ({
        // Schale mit zwei Dampffaeden
        schale: [{ d: "M3.2 11.2h17.6a8.8 8.8 0 0 1-17.6 0z" },
                 { d: "M8.6 8.2c0-1.4 1.2-1.8 1.2-3.2M13.2 8.2c0-1.4 1.2-1.8 1.2-3.2" }],
        warnung: [{ d: "M12 4.2l8.8 15.2H3.2z" }, { d: "M12 9.6v4" },
                  { d: "M10.9 16.6a1.1 1.1 0 1 0 2.2 0 1.1 1.1 0 1 0-2.2 0z", fill: true }]
    })

    implicitWidth: size
    implicitHeight: size

    Repeater {
        model: root.pfade[root.art] || []
        Shape {
            required property var modelData
            width: 24
            height: 24
            preferredRendererType: Shape.CurveRenderer
            transform: Scale { xScale: root.size / 24; yScale: root.size / 24 }
            ShapePath {
                fillColor: modelData.fill ? root.color : "transparent"
                strokeColor: modelData.fill ? "transparent" : root.color
                strokeWidth: modelData.fill ? 0 : root.staerke
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: modelData.d }
            }
        }
    }
}
