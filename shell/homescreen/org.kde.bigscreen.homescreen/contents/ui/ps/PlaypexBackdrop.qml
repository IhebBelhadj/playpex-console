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
//
// In depth: with a depth map for the picture (playpex-depth, made once per
// picture: ~/.cache/playpex-console/depth/<md5 of its URL>.png), the zoom is a
// camera pushing in, the near parts growing more than the far ones, drifting
// a little sideways as it goes, and a new picture arrives from the side the
// focus came from (`travel`). One shader pass a picture (shaders/depth.frag),
// on top of the zoom it replaces: the motion is the zoom's, so once the 20 s
// zoom ends nothing moves and nothing is redrawn. A picture without a depth
// map shows flat (as before) and its map is asked for once it has stayed
// 1.5 s; when it arrives, the depth fades in.

import QtQuick
import QtCore
import org.kde.plasma.plasma5support as P5Support
import "../theme"
import "morph.js" as MorphPlan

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
    // pictures in depth (when they have a depth map); false: always flat
    property bool depth: true
    // where the next picture comes from: -1 the left, 1 the right, 0 still
    // (set it before changing `source`; it's used once)
    property real travel: 0
    // the theme (docs/themes.md): a picture leaving for its ground is pulled
    // into its morph point, one coming back grows out of it (morph.js)
    property var theme: null
    // the morph point and circle in this item (0 to 1, y down; item heights),
    // the home maps the theme's screen point onto the backdrop
    property point morphPoint: Qt.point(0.93, 0.5)
    property real morphRadius: 0.3
    readonly property color morphAccent: theme && theme.colors ? theme.colors.accent : "#FFC107"
    readonly property bool morphing: slotA.morphRunning || slotB.morphRunning

    readonly property string depthDir: String(StandardPaths.writableLocation(StandardPaths.GenericCacheLocation)) + "/playpex-console/depth/"
    function depthFor(url) {
        const s = String(url);
        return root.depth && s !== "" ? root.depthDir + Qt.md5(s) + ".png" : "";
    }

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
        const how = MorphPlan.plan(old && old !== slot ? old.wanted : "", slot.wanted, root.theme, root.reduceMotion);
        front = slot;
        slot.z = 0;
        slot.opacity = 1;
        slot.startZoom(root.travel);
        root.travel = 0;
        if (how.kind === "morph-in") slot.morphIn(how.duration);
        else slot.settle();
        if (old && old !== slot) {
            old.z = 1;
            if (how.kind === "morph-out") old.morphOut(how.duration);
            else old.fadeOut(how.duration || ConsoleTheme.backdropFadeDuration);
        }
        if (slot.wanted.toString() !== "" && slot.depthMix === 0 && root.depth) askLater.restart();
    }

    // ── depth maps, made on demand: the picture shown 1.5 s without one ──
    property var asked: ({})
    Timer {
        id: askLater
        interval: 1500
        onTriggered: {
            const slot = root.front;
            const url = slot ? slot.wanted.toString() : "";
            if (!url || slot.depthMix > 0 || root.asked[url]) return;
            const a = Object.assign({}, root.asked);
            a[url] = true;
            root.asked = a;
            // the executable engine runs it; its JSON comes back in onNewData
            depthTool.connectSource("/usr/local/bin/playpex-depth '" + url.replace(/'/g, "'\\''") + "' #" + Date.now());
        }
    }
    P5Support.DataSource {
        id: depthTool
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            depthTool.disconnectSource(source);
            let v = null;
            try { v = JSON.parse(String(data.stdout || "").trim().split("\n").pop()); } catch (e) {}
            if (v && v.depth) {
                for (const slot of [slotA, slotB]) slot.depthReady();
            }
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
        // the slow zoom, 0 → 1 (the camera's push-in and drift follow it)
        property real progress: 0
        // the arrival from the side, → 0
        property real glide: 0
        // 0: flat, 1: in depth (fades in when the map comes late)
        property real depthMix: 0
        // 0: the picture; 1: pulled into the theme's point (morph.frag)
        property real morph: 0
        readonly property bool morphRunning: morphAnim.running

        layer.enabled: slot.morph > 0.001
        layer.effect: ShaderEffect {
            property real progress: slot.morph
            property point point: slot.backdrop.morphPoint
            property real radius: slot.backdrop.morphRadius
            property real aspect: height > 0 ? width / height : 1
            property color accent: slot.backdrop.morphAccent
            fragmentShader: Qt.resolvedUrl("../../shaders/morph.frag.qsb")
        }

        // pulled into the point, then unloaded
        function morphOut(duration) {
            zoom.stop();
            arrive.stop();
            morphAnim.stop();
            morphAnim.from = slot.morph;
            morphAnim.to = 1;
            morphAnim.duration = duration * (1 - slot.morph);
            morphAnim.easing.type = Easing.InOutCubic;
            morphAnim.leaving = true;
            morphAnim.start();
        }
        // grown out of the point (from where a morph left it, else from the point)
        function morphIn(duration) {
            morphAnim.stop();
            const from = slot.morph > 0.001 ? slot.morph : 1;
            slot.morph = from;
            morphAnim.from = from;
            morphAnim.to = 0;
            morphAnim.duration = duration * from;
            morphAnim.easing.type = Easing.OutCubic;
            morphAnim.leaving = false;
            morphAnim.start();
        }
        // shown as it is (a fade brought it)
        function settle() {
            morphAnim.stop();
            slot.morph = 0;
        }

        function load(url) {
            fade.stop();
            morphAnim.stop();
            zoom.stop();
            arrive.stop();
            mix.stop();
            wanted = url;
            progress = 0;
            glide = 0;
            depthMix = 0;
            depthImage.source = "";
            if (url.toString() === "") {
                image.source = "";
                slot.backdrop.promote(slot);
            } else if (image.source.toString() === url.toString() && image.status === Image.Ready) {
                loadDepth();
            } else {
                image.source = url;
            }
        }

        // the picture is here: its depth map next (a local file: at once, or
        // an error), then it's shown
        function loadDepth() {
            const d = slot.backdrop.depthFor(slot.wanted);
            if (d === "") { slot.backdrop.promote(slot); return; }
            depthImage.waiting = true;
            depthImage.source = d;
        }
        // a depth map was just made: this slot's, perhaps
        function depthReady() {
            if (slot.wanted.toString() === "" || slot.depthMix > 0 || depthImage.waiting) return;
            depthImage.late = true;
            depthImage.source = "";
            depthImage.source = slot.backdrop.depthFor(slot.wanted);
        }

        function startZoom(from) {
            fade.stop();
            progress = 0;
            if (!slot.backdrop.reduceMotion) {
                zoom.restart();
                if (from !== 0) {
                    arrive.from = from * 0.04;
                    arrive.restart();
                }
            }
        }

        function fadeOut(duration) {
            zoom.stop();              // frozen where it was, as in Playpex
            arrive.stop();
            morphAnim.stop();
            fade.duration = duration;
            fade.restart();
        }

        Image {
            id: image
            anchors.fill: parent
            visible: false
            asynchronous: true
            cache: false
            // decoded a little larger than shown: the push-in magnifies it
            sourceSize.width: Math.ceil(slot.backdrop.width * (ConsoleTheme.backdropZoom + 0.15))
            onStatusChanged: {
                if (source.toString() !== slot.wanted.toString()) return;
                if (status === Image.Ready) slot.loadDepth();
                else if (status === Image.Error) slot.backdrop.promote(slot);
            }
        }
        Image {
            id: depthImage
            property bool waiting: false
            property bool late: false
            visible: false
            asynchronous: false
            cache: false
            smooth: true
            onStatusChanged: {
                if (status === Image.Ready) {
                    if (late) { late = false; mix.restart(); }
                    else slot.depthMix = 1;
                } else if (status !== Image.Error) {
                    return;
                }
                if (waiting) {
                    waiting = false;
                    slot.backdrop.promote(slot);
                }
            }
        }

        ShaderEffect {
            id: view
            anchors.fill: parent
            visible: image.status === Image.Ready
            property var source: image
            property var depthMap: depthImage
            // PreserveAspectCrop: the middle of the picture, at the item's shape
            readonly property real ia: image.implicitHeight > 0 ? image.implicitWidth / image.implicitHeight : 1
            readonly property real a: height > 0 ? width / height : 1
            property vector4d crop: ia > a ? Qt.vector4d(0.5 - a / ia / 2, 0, a / ia, 1)
                                           : Qt.vector4d(0, 0.5 - ia / a / 2, 1, ia / a)
            // the camera: the arrival, then a slow drift right and up over the zoom
            property point shift: Qt.point(slot.glide + 0.012 * (slot.progress - 0.5), -0.006 * slot.progress)
            property real zoom: slot.progress * (ConsoleTheme.backdropZoom - 1)
            property real dolly: 0.55
            property real focal: 0.35
            property real depthMix: slot.depthMix
            fragmentShader: Qt.resolvedUrl("../../shaders/depth.frag.qsb")
        }

        NumberAnimation {
            id: zoom
            target: slot
            property: "progress"
            from: 0
            to: 1
            duration: ConsoleTheme.backdropZoomDuration
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            id: arrive
            target: slot
            property: "glide"
            to: 0
            duration: 1400
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            id: mix
            target: slot
            property: "depthMix"
            from: 0
            to: 1
            duration: 900
            easing.type: Easing.InOutQuad
        }

        NumberAnimation {
            id: morphAnim
            property bool leaving: false
            target: slot
            property: "morph"
            onFinished: {
                if (!leaving || slot.backdrop.front === slot) return;
                slot.opacity = 0;
                slot.morph = 0;
                image.source = "";
                depthImage.source = "";
            }
        }

        NumberAnimation {
            id: fade
            target: slot
            property: "opacity"
            to: 0
            duration: ConsoleTheme.backdropFadeDuration
            easing.type: Easing.OutQuad
            // what has faded out is unloaded
            onFinished: if (slot.backdrop.front !== slot) { image.source = ""; depthImage.source = ""; }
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
