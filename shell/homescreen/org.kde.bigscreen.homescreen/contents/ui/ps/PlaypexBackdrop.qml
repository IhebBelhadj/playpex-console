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
    // who owns the background (ui/world): 1 the world's black hole (no
    // picture here), 0 this picture; between, the handover, which the world
    // draws (it takes this item as a texture while `handing`): a picture leaving
    // for nothing is taken into the black hole, one arriving emerges from it
    // (morph.js). Between two pictures, the usual fade; the world stays out.
    property real cover: 1
    property bool handing: false
    // the gulp after the black hole lands (0 → 1 over 900 ms; 1: none): the
    // world swells the sphere and flashes its rim; the shape of it is in world.frag
    property real wake: 1
    NumberAnimation { id: wakeAnim; target: root; property: "wake"; from: 0; to: 1; duration: 900; easing.type: Easing.Linear }
    readonly property bool morphing: handing
    readonly property var slots: [slotA, slotB]
    // the picture being taken (drawn until the world has it)
    property Item leaving: null

    NumberAnimation {
        id: coverAnim
        target: root
        property: "cover"
        onFinished: root.handed()
    }
    function handed() {
        // the black hole has it back: it swells as it swallows
        if (root.handing && root.cover === 1 && !root.reduceMotion) wakeAnim.restart();
        root.handing = false;
        if (root.leaving && root.leaving !== root.front) root.leaving.clear();
        root.leaving = null;
    }
    // the world takes the background back (to 1) or gives it (to 0)
    function hand(to, duration, easing, viaWorld) {
        coverAnim.stop();
        root.handing = viaWorld && root.cover !== to;
        coverAnim.from = root.cover;
        coverAnim.to = to;
        // from where an interrupted handover left it
        coverAnim.duration = Math.max(1, duration * Math.abs(to - root.cover));
        coverAnim.easing.type = easing;
        coverAnim.start();
    }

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
        // a handover cut short: the picture it was taking goes at once
        if (root.leaving && root.leaving !== slot) root.leaving.clear();
        root.leaving = null;
        const shown = old && old !== slot && old.opacity > 0 ? old.wanted : "";
        const how = MorphPlan.plan(shown, slot.wanted, root.reduceMotion);
        const picture = slot.wanted.toString() !== "";
        front = slot;
        slot.z = 0;
        slot.opacity = 1;
        slot.startZoom(root.travel);
        root.travel = 0;
        if (how.kind === "morph-out") {
            // the black hole takes it: the picture stays drawn (by the world) until it's gone
            old.z = 1;
            old.freeze();
            root.leaving = old;
            root.hand(1, how.duration, Easing.InQuart, true);   // gravity: gathers, then slams in
        } else if (how.kind === "morph-in") {
            // the picture emerges from the black hole
            if (old && old !== slot) old.clear();
            root.hand(0, how.duration, Easing.OutExpo, true);   // a burst
        } else {
            if (old && old !== slot) {
                old.z = 1;
                old.fadeOut(how.duration || ConsoleTheme.backdropFadeDuration);
            }
            // a short fade (reduced motion) or a picture to a picture: no horizon
            root.hand(picture ? 0 : 1, how.duration || 300, Easing.InOutQuad, false);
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
        // held still while the world takes it
        function freeze() {
            zoom.stop();
            arrive.stop();
            fade.stop();
        }
        // gone, unloaded
        function clear() {
            freeze();
            slot.opacity = 0;
            if (slot.backdrop.front !== slot) {
                image.source = "";
                depthImage.source = "";
            }
        }

        function load(url) {
            fade.stop();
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
