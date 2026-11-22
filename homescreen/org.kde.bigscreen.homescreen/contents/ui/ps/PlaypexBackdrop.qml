// Playpex's moving backdrop, as Playpex TV's shell draws it
// (apps/tv/src/app/app.component.ts / .scss):
//
//   each new image zooms slowly from 1 to 1.13 over 20 s, centred, easing
//   out (GSAP's default, power1.out = OutQuad); the image before it stays on
//   top, frozen where its zoom was, and fades out over 1 s; the whole is
//   graded like Playpex's CSS filter: saturate(.9) contrast(.8) brightness(.9)
//   (Playpex's 5 dp blur is left out on the console).
//
// The new image is shown once it has loaded (Playpex swaps at once and may
// show a half-loaded picture). With reduceMotion the zoom stops and changes
// are instant. Images are decoded at the item's size.

import QtQuick
import "../theme"

Item {
    id: root

    // the image to show (a file or an http(s) URL); "" fades to nothing
    property url source: ""
    property bool reduceMotion: PlaypexTheme.reduceMotion
    // the grade (CSS filter values); 1 = unchanged. graded: false skips the
    // shader pass entirely
    property bool graded: true
    // an optional fade: an item whose alpha the backdrop takes (1 = shown);
    // drawn in the same pass as the grade
    property Item mask: null
    property real saturation: 0.9
    property real contrast: 0.8
    property real brightness: 0.9

    clip: true

    // the two slots; `front` is the one zooming, under the one fading out
    property Item front: null

    onSourceChanged: show(source)
    Component.onCompleted: if (source.toString() !== "") show(source)

    function show(url) {
        const next = front === slotA ? slotB : slotA;
        next.load(url);
    }

    // called by a slot once its image is ready (or failed, or empty)
    function promote(slot) {
        const old = front;
        front = slot;
        slot.z = 0;
        slot.opacity = 1;
        slot.startZoom();
        if (old && old !== slot) {
            old.z = 1;
            old.fadeOut();
        }
    }

    // one of the two images (an inline component sees no outer ids: the
    // backdrop comes in as a property)
    component Slot: Item {
        id: slot
        required property Item backdrop
        anchors.fill: parent
        opacity: 0

        property url wanted: ""

        function load(url) {
            fade.stop();
            zoom.stop();
            wanted = url;
            image.scale = 1;
            if (url.toString() === "") {
                image.source = "";
                slot.backdrop.promote(slot);
            } else if (image.source.toString() === url.toString() && image.status === Image.Ready) {
                slot.backdrop.promote(slot);
            } else {
                image.source = url;
            }
        }

        function startZoom() {
            fade.stop();
            image.scale = 1;
            if (!slot.backdrop.reduceMotion) {
                zoom.restart();
            }
        }

        function fadeOut() {
            zoom.stop();              // frozen where it was, as in Playpex
            if (slot.backdrop.reduceMotion) {
                slot.opacity = 0;
                image.source = "";
            } else {
                fade.restart();
            }
        }

        Image {
            id: image
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize.width: Math.ceil(slot.backdrop.width * ConsoleTheme.backdropZoom)
            transformOrigin: Item.Center
            onStatusChanged: {
                if (source.toString() === slot.wanted.toString() && (status === Image.Ready || status === Image.Error)) {
                    slot.backdrop.promote(slot);
                }
            }
        }

        NumberAnimation {
            id: zoom
            target: image
            property: "scale"
            from: 1
            to: ConsoleTheme.backdropZoom
            duration: ConsoleTheme.backdropZoomDuration
            easing.type: Easing.OutQuad
        }

        NumberAnimation {
            id: fade
            target: slot
            property: "opacity"
            to: 0
            duration: ConsoleTheme.backdropFadeDuration
            easing.type: Easing.OutQuad
            // what has faded out is unloaded
            onFinished: if (slot.backdrop.front !== slot) image.source = ""
        }
    }

    Item {
        id: stack
        anchors.fill: parent

        layer.enabled: root.graded
        layer.effect: ShaderEffect {
            property real saturation: root.saturation
            property real contrast: root.contrast
            property real brightness: root.brightness
            property real useMask: root.mask ? 1 : 0
            property var maskSource: ShaderEffectSource {
                sourceItem: root.mask
                hideSource: true
            }
            fragmentShader: Qt.resolvedUrl("../../shaders/grade.frag.qsb")
        }

        Slot { id: slotA; backdrop: root }
        Slot { id: slotB; backdrop: root }
    }
}
