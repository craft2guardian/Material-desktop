pragma Singleton

// Battery and power mode, through UPower and power-profiles-daemon.
// On a desktop PC with no battery, `available` is false and the battery
// UI hides itself.
import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool available: UPower.devices.values.some(d => d.isLaptopBattery)

    // Newer Quickshell reports 0–1, older 0–100; show 0–100 either way.
    readonly property real percent: {
        const p = device?.percentage ?? 0;
        return p <= 1 ? p * 100 : p;
    }

    readonly property bool charging: device?.state === UPowerDeviceState.Charging
        || device?.state === UPowerDeviceState.PendingCharge
    readonly property bool full: device?.state === UPowerDeviceState.FullyCharged
    readonly property bool pluggedIn: !UPower.onBattery
    readonly property real secondsLeft: charging ? (device?.timeToFull ?? 0) : (device?.timeToEmpty ?? 0)

    readonly property bool healthSupported: device?.healthSupported ?? false
    readonly property real health: {
        const h = device?.healthPercentage ?? 0;
        return h <= 1 ? h * 100 : h;
    }

    readonly property string icon: charging ? "battery_charging_full"
        : percent >= 95 ? "battery_full"
        : `battery_${Math.max(0, Math.min(6, Math.floor(percent / 100 * 7)))}_bar`

    readonly property bool low: !charging && percent <= 15

    readonly property string timeText: formatDuration(secondsLeft)

    readonly property string statusText: full || (pluggedIn && percent >= 99) ? "Fully charged"
        : charging ? (timeText !== "" ? `Charging · ${timeText} until full` : "Charging")
        : pluggedIn ? "Plugged in, not charging"
        : (timeText !== "" ? `${timeText} left` : "On battery")

    function formatDuration(seconds) {
        if (!seconds || seconds <= 0)
            return "";
        const h = Math.floor(seconds / 3600);
        const m = Math.round((seconds % 3600) / 60);
        return h > 0 ? `${h} h ${m} min` : `${m} min`;
    }

    // --- Power mode -----------------------------------------------------

    readonly property int profile: PowerProfiles.profile
    readonly property bool hasPerformance: PowerProfiles.hasPerformanceProfile

    readonly property var profiles: {
        const list = [
            { id: PowerProfile.PowerSaver, label: "Power saver", icon: "eco" },
            { id: PowerProfile.Balanced, label: "Balanced", icon: "balance" }
        ];
        if (hasPerformance)
            list.push({ id: PowerProfile.Performance, label: "Performance", icon: "speed" });
        return list;
    }

    readonly property var currentProfile: profiles.find(p => p.id === profile) ?? profiles[1]

    function setProfile(id) {
        PowerProfiles.profile = id;
    }

    function nextProfile() {
        const i = profiles.findIndex(p => p.id === profile);
        setProfile(profiles[(i + 1) % profiles.length].id);
    }
}
