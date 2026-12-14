pragma Singleton

// Sound: default output (speakers/headphones) and input (microphone),
// through PipeWire.
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property real micVolume: source?.audio?.volume ?? 0
    readonly property bool micMuted: source?.audio?.muted ?? false

    // Hardware outputs and inputs (not app streams).
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var inputs: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream)

    readonly property string icon: !sink ? "volume_off"
        : muted || volume <= 0.001 ? "volume_off"
        : volume < 0.34 ? "volume_mute"
        : volume < 0.67 ? "volume_down"
        : "volume_up"

    readonly property string micIcon: micMuted || micVolume <= 0.001 ? "mic_off" : "mic"

    function clamp(v) {
        return Math.max(0, Math.min(1, v));
    }

    function setVolume(v) {
        if (!sink?.audio)
            return;
        sink.audio.muted = false;
        sink.audio.volume = clamp(v);
    }

    function changeVolume(delta) {
        setVolume(volume + delta);
    }

    function toggleMute() {
        if (sink?.audio)
            sink.audio.muted = !sink.audio.muted;
    }

    function setMicVolume(v) {
        if (!source?.audio)
            return;
        source.audio.muted = false;
        source.audio.volume = clamp(v);
    }

    function toggleMicMute() {
        if (source?.audio)
            source.audio.muted = !source.audio.muted;
    }

    function setOutput(node) {
        Pipewire.preferredDefaultAudioSink = node;
    }

    function setInput(node) {
        Pipewire.preferredDefaultAudioSource = node;
    }

    function name(node) {
        return node?.description || node?.nickname || node?.name || "Unknown device";
    }

    function deviceIcon(node, isInput) {
        const n = `${node?.name ?? ""} ${node?.description ?? ""}`.toLowerCase();
        if (isInput)
            return /headset|headphone|bluez/.test(n) ? "headset_mic" : "mic";
        if (/headphone|headset/.test(n))
            return "headphones";
        if (/bluez|bluetooth/.test(n))
            return "bluetooth";
        if (/hdmi|displayport|\bdp\b/.test(n))
            return "tv";
        return "speaker";
    }

    // PipeWire nodes must be bound before their volume can be read or set.
    PwObjectTracker {
        objects: [root.sink, root.source].filter(n => n)
    }
}
