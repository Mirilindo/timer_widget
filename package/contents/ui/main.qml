import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtMultimedia
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.notification

PlasmoidItem {
    id: root

    // ===== State =====
    // Two modes share the same display and buttons:
    //  - countdown: counts down from `target` (a duration picked in the menu);
    //  - stopwatch: counts up from zero, with no end.
    // The mode, the last picked duration and the running/paused state are remembered in
    // hidden config entries, so the widget comes back as it was left after a Plasma
    // restart (see restoreRunState for the limits).
    readonly property bool chrono: Plasmoid.configuration.timerMode === 1
    property bool running: false

    // Countdown.
    // target    = picked duration (seconds); remaining = seconds left (shown);
    // endTime   = wall-clock epoch (ms) at which it hits zero, valid only while running.
    //             Counting from the clock instead of ticks keeps it accurate over long
    //             durations and survives system sleep.
    // total     = reference of the current run for the ring and the warning color: the
    //             picked duration, raised when the + button goes above it. Reset always
    //             goes back to `target`, never to `total`.
    // targetName = optional name of the picked duration, shown in the notification.
    property int target: 0
    property int total: 0
    property int remaining: 0
    property double endTime: 0
    property string targetName: ""
    // "Until a time" countdown: runs to a clock time (endTime), cannot be paused, and
    // leaves the picked duration (`target`) alone. Cleared by Reset, by the next Start, by
    // the wheel at rest and by + from 00:00 (not when it ends: the end notification still
    // needs it). untilEnd = that clock time.
    property bool untilMode: false
    property double untilEnd: 0
    // Paused by the user (countdown or stopwatch), as opposed to at rest: kept as its own
    // state, since "time left = picked duration" can also happen during a pause.
    property bool paused: false
    // The current countdown was started by the "+1 min" notification button: its end
    // notification says "1 min", not the picked duration and its name.
    property bool snoozed: false
    // Length of the current run in seconds: the picked duration, plus or minus what was changed
    // since (+/- buttons, wheel during a pause). Given in the end notification. Not saved:
    // after a Plasma restart, the picked duration, or the time left if it is longer.
    property int runLength: 0
    // Overtime (option, off by default): the countdown reached zero and keeps counting, shown
    // as a negative time. `remaining` stays 0 and endTime keeps the moment it hit zero;
    // overtimeSecs = whole seconds since then. Can be paused and resumed; ends with Reset,
    // + (a new countdown of that time), the notification buttons or a choice in the menu.
    property bool overtime: false
    property int overtimeSecs: 0

    // Stopwatch.
    // elapsedMs    = time accumulated by finished run segments (the paused value);
    // runStartTime = wall-clock epoch (ms) at which the current segment started;
    // elapsed      = whole seconds shown, refreshed by the Timer below.
    property double elapsedMs: 0
    property double runStartTime: 0
    property int elapsed: 0

    // Seconds shown by the digits and the tooltip, whatever the mode.
    readonly property int shown: root.chrono ? root.elapsed
        : root.overtime ? -root.overtimeSecs : root.remaining
    // Something has happened since the last reset (drives the compact ring/bar).
    readonly property bool active: root.chrono
        ? (root.running || root.paused || root.elapsed > 0)
        : (root.running || root.paused || (root.target > 0 && root.remaining !== root.target))

    // Warning color: when the remaining time is <= warnPercent % of the total (and > 0).
    readonly property bool warnActive: !root.chrono
        && Plasmoid.configuration.warnEnabled
        && root.total > 0
        && root.remaining > 0
        && root.remaining <= root.total * Plasmoid.configuration.warnPercent / 100

    // A configured color if it is a valid hex code (#rgb, #rrggbb, #aarrggbb), otherwise
    // the fallback: a half-typed code must not break the digits color.
    function colorOr(value, fallback) {
        return /^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(value) ? value : fallback
    }

    // Digits color, shared by every view: red once the countdown is over, warning color
    // near the end, otherwise the configured (or theme) color.
    readonly property color digitsColor: (!root.chrono && root.remaining <= 0)
        ? Kirigami.Theme.negativeTextColor
        : root.warnActive
          ? root.colorOr(Plasmoid.configuration.warnColor, Kirigami.Theme.negativeTextColor)
          : root.colorOr(Plasmoid.configuration.fontColor, Kirigami.Theme.textColor)
    readonly property string digitsFamily: Plasmoid.configuration.fontFamily !== ""
        ? Plasmoid.configuration.fontFamily : Kirigami.Theme.defaultFont.family
    // Same-width digits (OpenType "tnum"), so the text keeps its width every second with
    // fonts whose digits differ in width (no effect on fonts without this feature).
    readonly property var digitsFeatures: ({ "tnum": 1 })

    Component.onCompleted: {
        root.target = Math.max(1, Plasmoid.configuration.lastDuration)
        root.total = root.target
        root.remaining = root.target
        root.targetName = Plasmoid.configuration.lastDurationName
        root.restoreRunState()
        root.runLength = root.total
        root.rebuildPresets()
    }

    // ===== Running state across a Plasma restart =====
    // Plasma may restart (crash, update) while a countdown runs: it must not be lost.
    // The widget cannot tell a short restart from a logout or a reboot, so:
    //  - a countdown still running resumes; one that ended meanwhile goes back to its
    //    duration WITHOUT a sound, with a silent notification saying when it ended;
    //  - a running stopwatch resumes (the time away counts), unless it would then show
    //    12 h or more (counted on the time shown, pauses excluded): it is reset;
    //  - a paused countdown or stopwatch stays paused at the same time;
    //  - overtime resumes too (the time away counts), with the stopwatch's 12 h limit.
    readonly property double maxStopwatchResumeMs: 12 * 3600 * 1000
    // Written on each start / pause / reset / time change, never every second. Reads the
    // mode from the config, not root.chrono, which may lag right after setMode().
    function saveRunState() {
        var chrono = Plasmoid.configuration.timerMode === 1
        var st = 0
        var stamp = 0
        if (chrono) {
            if (root.running) { st = 1; stamp = root.runStartTime - root.elapsedMs }
            else if (root.elapsedMs > 0) { st = 2; stamp = root.elapsedMs }
        } else if (root.overtime) {
            if (root.running) { st = 4; stamp = root.endTime }
            else if (root.overtimeSecs > 0) { st = 5; stamp = root.overtimeSecs }
        } else {
            // 3 = running "until a time" (cannot be paused after the restart either).
            if (root.running) { st = root.untilMode ? 3 : 1; stamp = root.endTime }
            else if (root.paused && root.remaining > 0) { st = 2; stamp = root.remaining }
        }
        if (Plasmoid.configuration.runState !== st) Plasmoid.configuration.runState = st
        if (Plasmoid.configuration.runStamp !== stamp) Plasmoid.configuration.runStamp = stamp
    }
    function restoreRunState() {
        var st = Plasmoid.configuration.runState
        var stamp = Plasmoid.configuration.runStamp
        var now = Date.now()
        if (st === 0 || !(stamp > 0)) return
        if (root.chrono) {
            if (st === 1 && now - stamp >= 0 && now - stamp < root.maxStopwatchResumeMs) {
                root.elapsedMs = 0
                root.runStartTime = stamp
                root.elapsed = Math.floor((now - stamp) / 1000)
                root.running = true
                return
            }
            if (st === 2) {
                root.elapsedMs = stamp
                root.elapsed = Math.floor(stamp / 1000)
                root.paused = true
                return
            }
        } else {
            if (st === 4 && now - stamp >= 0 && now - stamp < root.maxStopwatchResumeMs) {
                root.endTime = stamp
                root.remaining = 0
                root.overtimeSecs = Math.floor((now - stamp) / 1000)
                root.overtime = true
                root.running = true
                return
            }
            if (st === 5) {
                root.remaining = 0
                root.overtimeSecs = Math.round(stamp)
                root.overtime = true
                root.paused = true
                return
            }
            if ((st === 1 || st === 3) && stamp > now) {
                root.endTime = stamp
                root.remaining = Math.ceil((stamp - now) / 1000)
                root.total = Math.max(root.target, root.remaining)
                if (st === 3) {
                    root.untilMode = true
                    root.untilEnd = stamp
                    root.total = root.remaining
                }
                root.running = true
                return
            }
            if (st === 1 || st === 3) {
                root.notifyMissedEnd(stamp, st === 3)
            } else if (st === 2) {
                root.remaining = Math.min(Math.round(stamp), root.maxSeconds)
                root.total = Math.max(root.target, root.remaining)
                root.paused = true
                return
            }
        }
        // Not resumable (ended meanwhile, stopwatch too old): stopped, state cleared.
        root.saveRunState()
    }
    // The countdown ended while Plasma was not running: say so, but no sound.
    // `until`: it was an "until a time" countdown, so the picked duration's name is not its.
    function notifyMissedEnd(endMs, until) {
        if (!Plasmoid.configuration.showNotification) return
        doneNotification.title = root.targetName !== "" && !until
            ? lang.tr("notifTitleNamed", root.targetName)
            : lang.t("notifTitle")
        doneNotification.text = lang.tr("endedAt", root.fmtClock(endMs))
        root.setNotificationActions(until)
        doneNotification.sendEvent()
    }
    // Clock time of an epoch in ms, in the user's short format (15:30, 3:30 PM).
    function fmtClock(ms) {
        return Qt.formatTime(new Date(ms), Qt.locale().timeFormat(Locale.ShortFormat))
    }

    // Translations (strings.js)
    Translations { id: lang }

    // Middle click anywhere on the widget = Start/Pause (Plasma convention: an applet's
    // middle click is its quick secondary action). It must be ACCEPTED here: on the
    // desktop, a middle click that no item takes goes to the desktop, which pastes the
    // selection as a new note widget. Lies under the representations, which only take
    // the left button, so it gets every middle click on the widget (desktop and panel).
    // Turned off in the settings, the click is still accepted (and does nothing), so the
    // desktop does not paste a note either.
    MiddleClickArea { anchors.fill: parent }
    component MiddleClickArea: MouseArea {
        acceptedButtons: Qt.MiddleButton
        onClicked: if (Plasmoid.configuration.middleClickToggle) root.toggle()
    }

    // ===== Formatting =====
    function pad(n) { return n < 10 ? "0" + n : "" + n }
    // Digits: mm:ss, or hh:mm:ss from one hour (always with `withHours`).
    // Negative (overtime): the same with a minus sign in front.
    function fmt(s, withHours) {
        if (s < 0) return "−" + root.fmt(-s, withHours)
        var h = Math.floor(s / 3600)
        var m = Math.floor((s % 3600) / 60)
        var sec = s % 60
        return (h > 0 || withHours ? pad(h) + ":" : "") + pad(m) + ":" + pad(sec)
    }
    // Readable duration, zero parts omitted: 15 min / 1 h / 1 h 30 min / 45 s.
    // Used by the menu, the notification and the +/- button texts.
    function fmtLong(s) {
        var h = Math.floor(s / 3600)
        var m = Math.floor((s % 3600) / 60)
        var sec = s % 60
        var parts = []
        if (h > 0) parts.push(h + " h")
        if (m > 0) parts.push(m + " min")
        if (sec > 0) parts.push(sec + " s")
        return parts.length > 0 ? parts.join(" ") : "0 s"
    }

    // ===== Actions =====
    function liveElapsedMs() {
        return root.elapsedMs + (root.running ? (Date.now() - root.runStartTime) : 0)
    }
    function start() {
        root.stopSound()
        // After an "until" countdown (ended or stopped at zero), Start runs the picked
        // duration again.
        root.untilMode = false
        root.paused = false
        if (root.chrono) {
            root.runStartTime = Date.now()
            root.running = true
            root.saveRunState()
            return
        }
        if (root.overtime) {
            // Paused overtime goes on from the time shown.
            root.endTime = Date.now() - root.overtimeSecs * 1000
            root.running = true
            root.saveRunState()
            return
        }
        if (root.remaining <= 0) {
            // A new run of the picked duration (not a resume).
            root.snoozed = false
            root.runLength = root.target
            root.total = root.target
            root.remaining = root.target
        }
        root.endTime = Date.now() + root.remaining * 1000
        root.running = true
        root.saveRunState()
    }
    function pause() {
        if (root.chrono) {
            root.elapsedMs = root.liveElapsedMs()
            root.running = false
            root.paused = true
            root.elapsed = Math.floor(root.elapsedMs / 1000)
            root.saveRunState()
            return
        }
        if (root.overtime) {
            // Pausing overtime also silences the end sound.
            root.stopSound()
            root.overtimeSecs = Math.max(0, Math.floor((Date.now() - root.endTime) / 1000))
            root.running = false
            root.paused = true
            root.saveRunState()
            return
        }
        var left = Math.max(0, Math.ceil((root.endTime - Date.now()) / 1000))
        root.remaining = left
        root.running = false
        root.paused = left > 0
        // Paused in the last instant, before the clock timer saw the end: finish normally.
        if (left === 0) {
            root.endTime = 0
            root.onFinished()
        }
        root.saveRunState()
    }
    // An "until a time" countdown cannot be paused (button, menu and middle click), but its
    // overtime can.
    readonly property bool canPause: !(root.running && root.untilMode && !root.overtime)
    function toggle() {
        if (!root.canPause) return
        if (root.running) root.pause()
        else root.start()
    }
    // Always the same thing: back to the picked duration (countdown) or to zero (stopwatch).
    function reset() {
        root.stopSound()
        root.running = false
        root.untilMode = false
        root.paused = false
        root.snoozed = false
        root.overtime = false
        root.overtimeSecs = 0
        root.endTime = 0
        root.runLength = root.target
        root.total = root.target
        root.remaining = root.target
        root.elapsedMs = 0
        root.runStartTime = 0
        root.elapsed = 0
        root.saveRunState()
    }
    function setMode(m) {
        if (Plasmoid.configuration.timerMode !== m) Plasmoid.configuration.timerMode = m
    }
    // Menu: a countdown duration, started at once like the other entries ("Until a time…",
    // "Start stopwatch"), and remembered for the next session. Written without start(), which
    // relies on root.chrono: it may update only after the mode change is processed.
    function chooseDuration(s, name) {
        root.setMode(0)
        root.reset()
        root.target = s
        root.runLength = s
        root.total = s
        root.remaining = s
        root.targetName = name ? name : ""
        Plasmoid.configuration.lastDuration = s
        Plasmoid.configuration.lastDurationName = root.targetName
        root.endTime = Date.now() + s * 1000
        root.running = true
        root.saveRunState()
    }
    // Menu: count down to a clock time (epoch ms), started at once. The picked duration
    // (target, lastDuration) is left alone: Reset goes back to it.
    function startUntil(ms) {
        root.setMode(0)
        root.reset()
        var left = Math.ceil((ms - Date.now()) / 1000)
        if (left <= 0) return
        root.untilMode = true
        root.untilEnd = ms
        root.endTime = ms
        root.total = left
        root.remaining = left
        root.running = true
        root.saveRunState()
    }
    // Menu: start the stopwatch from zero (restarts it if it was running). Written without
    // relying on root.chrono, which may update only after the mode change is processed.
    function startStopwatch() {
        root.setMode(1)
        root.reset()
        root.runStartTime = Date.now()
        root.running = true
        root.saveRunState()
    }
    // +/- buttons: add (or remove) time to the countdown, running or paused.
    function addSeconds(delta) {
        if (root.chrono) return
        // Changing the time stops the end sound, like the wheel, Start and Reset.
        root.stopSound()
        // Overtime: − has nothing to remove; + leaves it for a new countdown of that time
        // (still running if it was), not for the few seconds left after the subtraction.
        var wasOvertime = root.overtime
        if (wasOvertime && delta <= 0) return
        root.overtime = false
        root.overtimeSecs = 0
        var base = wasOvertime ? 0 : root.running
            ? Math.max(0, Math.ceil((root.endTime - Date.now()) / 1000))
            : root.remaining
        var v = Math.max(0, base + delta)
        root.runLength += v - base
        // From 00:00 (stopped), + starts a new run of that time, like the "+1 min"
        // notification button: full ring, and its end notification says that time, not
        // the picked duration (Reset still goes back to the picked duration).
        if ((wasOvertime || !root.running) && base <= 0 && v > 0) {
            root.total = v
            root.runLength = v
            root.snoozed = true
            root.untilMode = false
        }
        root.remaining = v
        // Keep the ring/progress consistent if we went above the run's total (the picked
        // duration itself is left alone, so Reset still goes back to it).
        if (v > root.total) root.total = v
        // Stopped: time changed by hand is kept like a pause (Reset goes back to the picked
        // duration, the wheel changes the time left); back at zero, it is at rest again.
        if (!root.running) root.paused = v > 0
        if (root.running) {
            if (v <= 0) {
                // Reached zero by removing time: stop silently (no beep/notification).
                root.running = false
                root.endTime = 0
            } else if (root.untilMode) {
                // Move the clock time itself, exactly (15:00 + 1 min = 15:01).
                root.endTime += delta * 1000
                root.untilEnd = root.endTime
            } else {
                root.endTime = Date.now() + v * 1000
            }
        }
        root.saveRunState()
    }
    // Mouse wheel on a digit: changes the countdown by that digit's value (1 s, 10 s,
    // 1 min, 10 min, 1 h, 10 h), with carry (50:00 + 10 min = 01:00:00), within
    // 1 s .. 99:59:59. Only on a stopped countdown, and if not turned off in the settings
    // (then the wheel is not taken at all: it goes back to Plasma).
    readonly property bool wheelEnabled: Plasmoid.configuration.wheelChangesDigits
        && !root.chrono && !root.running && !root.overtime
    readonly property int maxSeconds: 99 * 3600 + 59 * 60 + 59
    function wheelChange(unit, steps) {
        if (!root.wheelEnabled) return
        // At rest (or finished): the wheel changes the picked duration itself. Paused: like
        // the +/- buttons, only the time left changes, even if it comes back to the picked
        // duration on the way.
        var atRest = !root.paused || root.remaining <= 0
        // The wheel changes what is shown: at 00:00 (finished, or brought to zero with -),
        // it starts from zero, not from the picked duration that is not on screen.
        var base = root.remaining <= 0 ? 0 : atRest ? root.target : root.remaining
        // A notch that would leave the range is refused, not capped: from 03:32, -10 min
        // leaves 03:32 as it is (capping to 00:01 was confusing in tests).
        var sign = steps > 0 ? 1 : -1
        while (steps !== 0 && (base + unit * steps < 1 || base + unit * steps > root.maxSeconds))
            steps -= sign
        if (steps === 0) return
        // Changing the time stops the end sound, like Start and Reset.
        root.stopSound()
        var v = base + unit * steps
        if (atRest) {
            root.target = v
            root.runLength = v
            root.total = v
            root.remaining = v
            // The duration no longer matches a named timer, nor a "+1 min" or "until" run.
            root.targetName = ""
            root.snoozed = false
            root.untilMode = false
            saveDurationTimer.restart()
        } else {
            root.remaining = v
            root.runLength += v - base
            if (v > root.total) root.total = v
            root.saveRunState()
        }
    }
    // Remember a duration set with the wheel once the wheel stops, not at every notch.
    Timer {
        id: saveDurationTimer
        interval: 1000
        onTriggered: {
            Plasmoid.configuration.lastDuration = root.target
            Plasmoid.configuration.lastDurationName = root.targetName
        }
    }

    function onFinished() {
        var n = Plasmoid.configuration.beepCount
        if (n > 0) root.playEndSound(n)
        if (Plasmoid.configuration.showNotification) {
            // Set here, not bound: choosing another duration must not change a notification
            // that is still shown.
            // The picked duration's name only for a run of that duration (not "until a
            // time", not "+1 min").
            doneNotification.title = root.targetName !== "" && !root.untilMode && !root.snoozed
                ? lang.tr("notifTitleNamed", root.targetName)
                : lang.t("notifTitle")
            doneNotification.text = root.untilMode
                ? lang.tr("untilAt", root.fmtClock(root.untilEnd))
                : root.fmtLong(root.runLength)
            root.setNotificationActions(root.untilMode)
            doneNotification.sendEvent()
        }
    }

    // ===== End sound =====
    // The custom file if set, otherwise the bundled beep. If the custom file cannot be
    // played (missing, unplugged drive, unreadable), the bundled beep plays instead.
    // Loops still to play if the custom sound fails (0 = no custom sound waiting).
    property int pendingLoops: 0
    function stopSound() {
        root.pendingLoops = 0
        customSound.stop()
        bundledBeep.stop()
    }
    function playEndSound(n) {
        root.stopSound()
        var path = Plasmoid.configuration.customSoundPath
        if (path === "") {
            root.playBundled(n)
            return
        }
        root.pendingLoops = n
        // Reload the file each time: MediaPlayer reports a missing file only once, when it
        // loads it, and the file may have come back (or gone) since.
        customSound.source = ""
        customSound.source = path
        customSound.loops = n
        customSound.play()
    }
    function playBundled(n) {
        root.pendingLoops = 0
        bundledBeep.loops = n
        bundledBeep.play()
    }
    MediaPlayer {
        id: customSound
        audioOutput: AudioOutput { }
        onErrorOccurred: if (root.pendingLoops > 0) root.playBundled(root.pendingLoops)
        onMediaStatusChanged: if (mediaStatus === MediaPlayer.EndOfMedia) root.pendingLoops = 0
    }
    MediaPlayer {
        id: bundledBeep
        source: Qt.resolvedUrl("../sounds/freesound_community-beep-6-96243.mp3")
        audioOutput: AudioOutput { }
    }

    Notification {
        id: doneNotification
        componentName: "plasma_workspace"
        eventId: "notification"
        iconName: "chronometer"
        // Buttons in the end notification. They do nothing if a countdown is running or
        // paused, nor in stopwatch mode (an old notification must not change what was
        // started since). They do work during overtime.
        actions: [plusAction, restartAction]
    }
    NotificationAction {
        id: plusAction
        label: "+" + root.fmtLong(60)
        onActivated: root.snoozeOneMinute()
    }
    NotificationAction {
        id: restartAction
        label: lang.t("restart")
        onActivated: root.restartCountdown()
    }
    // No "Restart" after an "until a time" countdown: that time is past, and the picked
    // duration has nothing to do with it.
    function setNotificationActions(until) {
        doneNotification.actions = until ? [plusAction] : [plusAction, restartAction]
    }
    readonly property bool canRelaunch: !root.chrono
        && (root.overtime || (!root.running && !root.paused))
    // "+1 min": a one-minute countdown, started at once. Reset still goes back to the
    // picked duration.
    function snoozeOneMinute() {
        if (!root.canRelaunch) return
        root.overtime = false
        root.overtimeSecs = 0
        root.total = 60
        root.runLength = 60
        root.remaining = 60
        root.start()
        root.snoozed = true
    }
    // "Restart": the picked duration again, from the start.
    function restartCountdown() {
        if (!root.canRelaunch) return
        root.reset()
        root.start()
    }

    // Recompute the shown time from the clock while running. The value is derived from
    // endTime / runStartTime, so there is no drift and a wake-from-sleep simply catches up.
    Timer {
        interval: 200
        repeat: true
        running: root.running
        onTriggered: {
            if (root.chrono) {
                root.elapsed = Math.floor(root.liveElapsedMs() / 1000)
                return
            }
            var left = (root.endTime - Date.now()) / 1000
            if (root.overtime) {
                root.overtimeSecs = Math.max(0, Math.floor(-left))
            } else if (left <= 0 && Plasmoid.configuration.overtimeEnabled) {
                // Same end (sound, notification), but the count goes on below zero.
                root.remaining = 0
                root.overtimeSecs = Math.floor(-left)
                root.overtime = true
                root.saveRunState()
                root.onFinished()
            } else if (left <= 0) {
                root.remaining = 0
                root.running = false
                root.endTime = 0
                root.saveRunState()
                root.onFinished()
            } else {
                root.remaining = Math.ceil(left)
            }
        }
    }

    Connections {
        target: Plasmoid.configuration
        function onPresetDurationsChanged() { Qt.callLater(root.rebuildPresets) }
        // Later, not at once: these change while a menu entry, destroyed by the rebuild, is
        // still running its handler.
        function onLastDurationChanged() { Qt.callLater(root.rebuildPresets) }
        function onLastDurationNameChanged() { Qt.callLater(root.rebuildPresets) }
    }

    // ===== Menus =====
    // Right-click menu:  Start/Pause, Reset | countdowns, other duration | stopwatch |
    // (Plasma's own entries). Clicking the stopped digits opens the same menu, without
    // Start/Reset (the "launch menu").
    PlasmaCore.Action {
        id: startAction
        text: root.running ? lang.t("pause") : lang.t("start")
        icon.name: root.running ? "media-playback-pause" : "media-playback-start"
        enabled: root.canPause
        onTriggered: root.toggle()
    }
    PlasmaCore.Action {
        id: resetAction
        text: lang.t("reset")
        icon.name: "chronometer-reset"
        onTriggered: root.reset()
    }
    PlasmaCore.Action { id: sep1; isSeparator: true }
    PlasmaCore.Action {
        id: customAction
        text: lang.t("customCountdown")
        icon.name: "document-edit"
        onTriggered: setTimeWindow.openWith(0)
    }
    PlasmaCore.Action {
        id: untilAction
        text: lang.t("untilTime")
        icon.name: "clock"
        onTriggered: setTimeWindow.openUntil()
    }
    PlasmaCore.Action { id: sep2; isSeparator: true }
    PlasmaCore.Action {
        id: stopwatchAction
        text: lang.t("startStopwatch")
        icon.name: "chronometer-start"
        onTriggered: root.startStopwatch()
    }
    // Separates our entries from the ones Plasma appends ("Configure Big Timer…").
    PlasmaCore.Action { id: sep3; isSeparator: true }

    property var presetActions: []
    Component {
        id: actionComponent
        PlasmaCore.Action { }
    }
    // presetDurations = JSON [{"s":seconds,"n":"name"}]; array order = menu order.
    function parsePresets() {
        var list = null
        try { list = JSON.parse(Plasmoid.configuration.presetDurations) } catch (e) { list = null }
        return Array.isArray(list) ? list : []
    }
    function rebuildPresets() {
        var old = root.presetActions
        var arr = []
        var list = root.parsePresets()
        // The current duration, if it is not in the list ("Other duration…", wheel): kept as
        // the last entry, to find it again after the stopwatch.
        var last = Plasmoid.configuration.lastDuration
        if (last > 0 && !list.some(function (p) { return p && parseInt(p.s) === last }))
            list.push({ s: last, n: Plasmoid.configuration.lastDurationName })
        for (var i = 0; i < list.length; i++) {
            if (!list[i]) continue
            var s = parseInt(list[i].s) || 0
            if (s <= 0) continue
            var nm = list[i].n ? String(list[i].n) : ""
            // "Countdown 15 min [name]". In a menu, "&" marks a keyboard shortcut: "&&" shows it.
            var label = lang.t("modeCountdown") + " " + root.fmtLong(s)
                + (nm ? " " + nm.replace(/&/g, "&&") : "")
            var a = actionComponent.createObject(root, { text: label })
            a.triggered.connect((function (ss, nn) {
                return function () { root.chooseDuration(ss, nn) }
            })(s, nm))
            arr.push(a)
        }
        root.presetActions = arr
        for (var j = 0; j < old.length; j++) old[j].destroy()
    }
    readonly property var launchActions: root.presetActions
        .concat([customAction, untilAction, sep2, stopwatchAction])

    Plasmoid.contextualActions: [startAction, resetAction, sep1]
        .concat(root.launchActions)
        .concat([sep3])

    PlasmaExtras.Menu {
        id: launchMenu
        placement: PlasmaExtras.Menu.BottomPosedLeftAlignedPopup
    }
    Component {
        id: menuItemComponent
        PlasmaExtras.MenuItem { }
    }
    // Items of the last opening, destroyed before building new ones (clearMenuItems only
    // takes them out of the menu).
    property var launchMenuItems: []
    // Opens the launch menu under `item` (the clicked digits).
    function openLaunchMenu(item) {
        launchMenu.clearMenuItems()
        for (var j = 0; j < root.launchMenuItems.length; j++) {
            // null if Plasma already deleted it.
            if (root.launchMenuItems[j]) root.launchMenuItems[j].destroy()
        }
        var created = []
        for (var i = 0; i < root.launchActions.length; i++) {
            var mi = menuItemComponent.createObject(launchMenu, { action: root.launchActions[i] })
            launchMenu.addMenuItem(mi)
            created.push(mi)
        }
        root.launchMenuItems = created
        launchMenu.visualParent = item
        launchMenu.openRelative()
    }

    // "Other duration…" window
    Window {
        id: setTimeWindow
        // Wide enough for the three boxes and their units.
        width: Math.max(Kirigami.Units.gridUnit * 18,
                        timeRow.implicitWidth + Kirigami.Units.largeSpacing * 2)
        height: Kirigami.Units.gridUnit * 9
        minimumWidth: width
        minimumHeight: height
        flags: Qt.Dialog
        // Not modal: an application-modal window would block the whole plasmashell process
        // (panels, desktop, other widgets) while it is open.
        title: setTimeWindow.until ? lang.t("untilTitle") : lang.t("setTimeTitle")
        color: Kirigami.Theme.backgroundColor

        // false = a duration (h min s); true = a clock time (hh : mm) to count down to.
        property bool until: false

        // Sets a box's value and makes it redraw its text even if the value is unchanged:
        // the box only reformats on a value change, and the minutes are written "05" for a
        // clock time but "5" for a duration (tested offscreen: "0" stayed "0" otherwise).
        function setBox(box, v) {
            box.value = v === box.from ? box.from + 1 : box.from
            box.value = v
        }
        // Selects a box's digits, so that typing replaces them. The boxes do it when they get
        // the focus (Tab); needed here too, since on a second opening the box still has it.
        function selectBox(box) {
            box.forceActiveFocus()
            if (box.contentItem && box.contentItem.selectAll) box.contentItem.selectAll()
        }
        component TimeBox: QQC2.SpinBox {
            onActiveFocusChanged: if (activeFocus && contentItem && contentItem.selectAll) contentItem.selectAll()
        }
        function openWith(sec) {
            setTimeWindow.until = false
            inH.value = Math.floor(sec / 3600)
            setTimeWindow.setBox(inM, Math.floor((sec % 3600) / 60))
            inS.value = sec % 60
            setTimeWindow.visible = true
            setTimeWindow.raise()
            setTimeWindow.requestActivate()
            setTimeWindow.selectBox(inM)
        }
        // Proposed time: in about 30 minutes, rounded up to 5 minutes.
        function openUntil() {
            setTimeWindow.until = true
            var d = new Date(Date.now() + 30 * 60 * 1000)
            var m = Math.ceil(d.getMinutes() / 5) * 5
            if (m >= 60) { d = new Date(d.getTime() + (60 - d.getMinutes()) * 60 * 1000); m = 0 }
            inH.value = d.getHours()
            setTimeWindow.setBox(inM, m)
            setTimeWindow.visible = true
            setTimeWindow.raise()
            setTimeWindow.requestActivate()
            setTimeWindow.selectBox(inH)
        }
        function accept() {
            if (setTimeWindow.until) {
                // Today at that time, or tomorrow if it is already past.
                var t = new Date()
                t.setHours(inH.value, inM.value, 0, 0)
                if (t.getTime() <= Date.now()) t.setDate(t.getDate() + 1)
                root.startUntil(t.getTime())
            } else {
                var s = inH.value * 3600 + inM.value * 60 + inS.value
                if (s > 0) root.chooseDuration(s, "")
            }
            setTimeWindow.visible = false
        }
        Shortcut {
            sequence: "Escape"
            onActivated: setTimeWindow.visible = false
        }
        Shortcut {
            sequences: ["Return", "Enter"]
            onActivated: setTimeWindow.accept()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.largeSpacing

            // Each box followed by its unit, written like in the menu ("1 h 30 min").
            RowLayout {
                id: timeRow
                Layout.alignment: Qt.AlignHCenter
                spacing: Kirigami.Units.smallSpacing
                // Clock time: hours 0-23, two-digit minutes, no seconds, "15 : 05".
                TimeBox {
                    id: inH; from: 0; to: setTimeWindow.until ? 23 : 99
                    wrap: setTimeWindow.until
                }
                QQC2.Label { text: setTimeWindow.until ? ":" : "h" }
                Item { implicitWidth: Kirigami.Units.largeSpacing; visible: !setTimeWindow.until }
                TimeBox {
                    id: inM; from: 0; to: 59
                    wrap: setTimeWindow.until
                    textFromValue: function (v, locale) {
                        return setTimeWindow.until ? root.pad(v) : Number(v).toLocaleString(locale, "f", 0)
                    }
                }
                QQC2.Label { text: "min"; visible: !setTimeWindow.until }
                Item { implicitWidth: Kirigami.Units.largeSpacing; visible: !setTimeWindow.until }
                TimeBox { id: inS; from: 0; to: 59; visible: !setTimeWindow.until }
                QQC2.Label { text: "s"; visible: !setTimeWindow.until }
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: Kirigami.Units.smallSpacing
                QQC2.Button {
                    text: lang.t("cancel")
                    onClicked: setTimeWindow.visible = false
                }
                QQC2.Button {
                    text: lang.t("ok")
                    onClicked: setTimeWindow.accept()
                }
            }
        }
    }

    // ===== Buttons =====
    // One shared size (points, 0 = theme default) and one "show text" option.
    // The icon is scaled ~1.4x the point size so it matches the text.
    readonly property int btnSize: Plasmoid.configuration.buttonSize
    readonly property bool btnText: Plasmoid.configuration.showButtonLabels
    // +/- only change a countdown.
    readonly property bool plusMinus: Plasmoid.configuration.showPlusMinus && !root.chrono

    component TimerButton: PlasmaComponents.Button {
        // Computed once and given to both sides: "icon.height: icon.width" is a binding loop,
        // since `icon` is a single grouped value.
        readonly property int iconPx: root.btnSize > 0 ? Math.round(root.btnSize * 1.4)
                                                       : Kirigami.Units.iconSizes.smallMedium  // 22 px: Breeze draws these icons up to 24
        icon.width: iconPx
        icon.height: iconPx
        font.pointSize: root.btnSize > 0 ? root.btnSize : Kirigami.Theme.defaultFont.pointSize
        display: root.btnText ? QQC2.AbstractButton.TextBesideIcon : QQC2.AbstractButton.IconOnly
        // Icon only: the text becomes a tooltip.
        QQC2.ToolTip.text: text
        QQC2.ToolTip.visible: hovered && !root.btnText
        // Keep the button square when it shows no text.
        Binding on implicitWidth {
            when: !root.btnText
            value: implicitHeight
        }
    }
    component StartButton: TimerButton {
        icon.name: root.running ? "media-playback-pause" : "media-playback-start"
        text: root.running ? lang.t("pause") : lang.t("start")
        enabled: root.canPause
        onClicked: root.toggle()
    }
    component ResetButton: TimerButton {
        icon.name: "chronometer-reset"
        text: lang.t("reset")
        onClicked: root.reset()
    }
    // +/- : plain "+"/"−" text (theme-neutral), with the step as suffix when texts are shown.
    component StepButton: PlasmaComponents.Button {
        property int sign: 1
        visible: root.plusMinus
        display: QQC2.AbstractButton.TextOnly
        font.pointSize: root.btnSize > 0 ? root.btnSize : Kirigami.Theme.defaultFont.pointSize
        text: (sign > 0 ? "+" : "−")
              + (root.btnText ? root.fmtLong(Plasmoid.configuration.quickStepSeconds) : "")
        onClicked: root.addSeconds(sign * Plasmoid.configuration.quickStepSeconds)
        Binding on implicitWidth {
            when: !root.btnText
            value: implicitHeight
        }
    }

    // ===== Views =====
    // Wheel support over a digits Label (put it inside the Label). Each digit's place is
    // measured with FontMetrics on the Label's own font, so it works with any font and
    // does not change how the digits are drawn.
    component DigitWheel: Item {
        id: dw
        readonly property Item label: parent
        // Extra condition set by the view (e.g. not in a vertical panel).
        property bool allowed: true
        readonly property bool wheelOn: root.wheelEnabled && dw.allowed
        anchors.fill: parent

        FontMetrics {
            id: fm
            font: dw.label.font
        }
        // One box per digit, left to right: x range of the glyph and its value in seconds,
        // read from the right (1 s, 10 s, 1 min, 10 min, 1 h, 10 h).
        // fm.font (not label.font) as argument: re-measured once fm has the new font.
        readonly property var boxes: dw.measure(dw.label.text, fm.font, dw.label.width)
        function measure(text, font, labelWidth) {
            // Where the text starts inside the Label (it may be centered in a wider Label).
            var inner = labelWidth - dw.label.leftPadding - dw.label.rightPadding
            var free = Math.max(0, inner - fm.advanceWidth(text))
            var align = dw.label.horizontalAlignment
            var x0 = dw.label.leftPadding
                + (align === Text.AlignHCenter ? free / 2 : align === Text.AlignRight ? free : 0)
            var list = []
            var values = [1, 10, 60, 600, 3600, 36000]
            var k = 0
            for (var i = text.length - 1; i >= 0; i--) {
                if (text[i] < "0" || text[i] > "9") continue
                list.unshift({
                    x1: x0 + fm.advanceWidth(text.substring(0, i)),
                    x2: x0 + fm.advanceWidth(text.substring(0, i + 1)),
                    unit: values[Math.min(k, values.length - 1)]
                })
                k++
            }
            return list
        }
        // Digit nearest to x (so the ":" has no dead zone).
        function unitAt(x) {
            var best = 0, dist = Infinity
            for (var i = 0; i < dw.boxes.length; i++) {
                var d = Math.abs(x - (dw.boxes[i].x1 + dw.boxes[i].x2) / 2)
                if (d < dist) { dist = d; best = dw.boxes[i].unit }
            }
            return best
        }
        function boxOf(unit) {
            for (var i = 0; i < dw.boxes.length; i++)
                if (dw.boxes[i].unit === unit) return dw.boxes[i]
            return null
        }

        // During a gesture, the digit picked at the first notch stays the target, even if
        // the text gets wider or narrower (50:00 -> 1:00:00) and moves under the pointer.
        // The lock is only for a still pointer: moving the mouse ends it at once, so the
        // next notch goes to the newly pointed digit (screen position, not position in the
        // text, since the text itself moves when it re-centers).
        property int lockedUnit: 0
        property real lockSceneX: 0
        property real acc: 0
        function unlock() { gestureEnd.stop(); dw.lockedUnit = 0; dw.acc = 0 }
        Timer {
            id: gestureEnd
            interval: 400
            onTriggered: { dw.lockedUnit = 0; dw.acc = 0 }
        }

        WheelHandler {
            id: wheel
            enabled: dw.wheelOn
            target: null
            orientation: Qt.Vertical
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: (event) => {
                // Same direction as the physical gesture, natural scrolling or not.
                var d = (event.inverted ? -1 : 1) * event.angleDelta.y
                if (d === 0) return
                if (dw.lockedUnit !== 0
                        && Math.abs(wheel.point.scenePosition.x - dw.lockSceneX) > 4)
                    dw.unlock()
                if (dw.lockedUnit === 0) {
                    dw.lockedUnit = dw.unitAt(wheel.point.position.x)
                    dw.lockSceneX = wheel.point.scenePosition.x
                }
                // Restart the count when the direction changes.
                if (dw.acc !== 0 && (d > 0) !== (dw.acc > 0)) dw.acc = 0
                dw.acc += d
                // One step per standard notch (120), the rest kept for touchpads.
                var steps = (dw.acc > 0 ? Math.floor : Math.ceil)(dw.acc / 120)
                if (steps !== 0) {
                    dw.acc -= steps * 120
                    root.wheelChange(dw.lockedUnit, steps)
                }
                gestureEnd.restart()
            }
        }
        HoverHandler {
            id: hover
            enabled: dw.wheelOn
            onPointChanged: {
                if (dw.lockedUnit !== 0
                        && Math.abs(hover.point.scenePosition.x - dw.lockSceneX) > 4)
                    dw.unlock()
            }
        }

        // Discreet underline under the digit the wheel would change.
        readonly property var shownBox: !dw.wheelOn ? null
            : dw.lockedUnit !== 0 ? dw.boxOf(dw.lockedUnit)
            : hover.hovered ? dw.boxOf(dw.unitAt(hover.point.position.x))
            : null
        Rectangle {
            visible: dw.shownBox !== null
            x: dw.shownBox ? dw.shownBox.x1 : 0
            width: dw.shownBox ? dw.shownBox.x2 - dw.shownBox.x1 : 0
            y: dw.label.baselineOffset + Math.max(1, fm.underlinePosition)
            height: Math.max(1, Math.round(fm.lineWidth))
            color: dw.label.color
            opacity: 0.6
        }
    }

    // The digits. Clicking them while stopped opens the launch menu; the wheel changes a
    // stopped countdown digit by digit.
    component Digits: QQC2.Label {
        id: digits
        // Desktop: always hh:mm:ss, so the widget has its final width from the start and
        // does not grow to the right when the time passes one hour (Plasma keeps a desktop
        // widget's top-left corner). Reserving the width instead was not picked up by
        // Plasma when the widget is first placed.
        property bool alwaysHours: false
        // Overtime: no hours before one hour ("−00:42"), in the width of "00:00:00", so the
        // minus sign does not widen the widget either.
        text: root.fmt(root.shown, digits.alwaysHours && !root.overtime)
        Layout.minimumWidth: digits.alwaysHours && root.overtime
            ? Math.ceil(dfm.advanceWidth("00:00:00")) : 0
        horizontalAlignment: Text.AlignHCenter
        font.family: root.digitsFamily
        font.features: root.digitsFeatures
        color: root.digitsColor
        // Fonts leave more room above the digits (accents) than below, so the digits sit
        // a bit low in their box and side buttons look too high. Shift the drawing (not the
        // layout) so the middle of a "0" is the middle of the box.
        property bool centerGlyphs: false
        FontMetrics {
            id: dfm
            font: digits.font
        }
        transform: Translate {
            y: {
                if (!digits.centerGlyphs) return 0
                var r = dfm.tightBoundingRect("0")
                return Math.round(digits.height / 2 - (digits.baselineOffset + r.y + r.height / 2))
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: !root.running
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.openLaunchMenu(digits)
        }
        DigitWheel { }
    }

    // Button layout: 0 = Reset left / Start right of the digits, 1 = below, 2 = above,
    // 3 = no buttons.
    readonly property int btnLayout: Plasmoid.configuration.buttonLayout

    component ButtonRow: RowLayout {
        spacing: Kirigami.Units.largeSpacing
        ResetButton { }
        StepButton { sign: -1 }
        StepButton { sign: 1 }
        StartButton { }
    }

    // Full view (desktop, and the popup opened from a panel).
    component TimerView: Item {
        implicitWidth: tvStack.implicitWidth + Kirigami.Units.largeSpacing * 2
        implicitHeight: tvStack.implicitHeight + Kirigami.Units.largeSpacing * 2

        // Middle click = Start/Pause here too: in the panel popup, the view is not inside
        // the root item, so the root's area does not cover it. First child = under the
        // buttons and digits, which only take the left button.
        MiddleClickArea { anchors.fill: parent }

        ColumnLayout {
            id: tvStack
            anchors.centerIn: parent
            spacing: Kirigami.Units.smallSpacing

            ButtonRow {
                Layout.alignment: Qt.AlignHCenter
                visible: root.btnLayout === 2
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Kirigami.Units.largeSpacing

                RowLayout {
                    visible: root.btnLayout === 0
                    spacing: Kirigami.Units.largeSpacing
                    ResetButton { }
                    StepButton { sign: -1 }
                }
                Digits {
                    Layout.alignment: Qt.AlignVCenter
                    font.pointSize: Plasmoid.configuration.fontSize
                    alwaysHours: !root.inPanel
                    // Only matters with the buttons beside the digits.
                    centerGlyphs: root.btnLayout === 0
                }
                RowLayout {
                    visible: root.btnLayout === 0
                    spacing: Kirigami.Units.largeSpacing
                    StepButton { sign: 1 }
                    StartButton { }
                }
            }

            ButtonRow {
                Layout.alignment: Qt.AlignHCenter
                visible: root.btnLayout === 1
            }
        }
    }

    // Plasma picks the representation: full view on the desktop, compact one in a panel.
    readonly property bool inPanel: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
                                    || Plasmoid.formFactor === PlasmaCore.Types.Vertical
    preferredRepresentation: root.inPanel ? compactRepresentation : fullRepresentation

    fullRepresentation: TimerView {
        // Without preferred/maximum sizes, the panel popup falls back to a default size
        // larger than the content.
        Layout.minimumWidth: implicitWidth
        Layout.minimumHeight: implicitHeight
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight
        Layout.maximumWidth: implicitWidth
        Layout.maximumHeight: implicitHeight
    }

    // Let the compact view use the panel's whole thickness instead of the standard icon
    // size. (The enum lives on Plasma::Applet, i.e. the Plasmoid attached object.)
    Plasmoid.constraintHints: Plasmoid.CanFillArea

    toolTipMainText: root.chrono ? lang.t("modeStopwatch") : lang.t("modeCountdown")
    // A running countdown also says when it ends ("Ends at 15:30"); a stopped one, that the
    // wheel changes its digits.
    toolTipSubText: root.fmt(root.shown)
        + (root.running && !root.chrono && !root.overtime ? "\n" + lang.tr("endsAt", root.fmtClock(root.endTime)) : "")
        + (root.wheelHintShown ? "\n" + lang.t("wheelHint") : "")
    // Plasma shows this tooltip over the panel applet only (none on the desktop, checked by
    // hand). There, the wheel only works in a horizontal panel that shows the time (same
    // rule as the compact view: panelDisplay 0, or 1 once started).
    readonly property bool wheelHintShown: root.wheelEnabled
        && Plasmoid.formFactor === PlasmaCore.Types.Horizontal
        && (Plasmoid.configuration.panelDisplay === 0
            || (Plasmoid.configuration.panelDisplay === 1 && root.active))
    // Custom tooltip content so both lines are centered (Plasma's default one is
    // left-aligned). The two texts above are kept for accessibility.
    toolTipItem: Item {
        implicitWidth: tipColumn.implicitWidth + Kirigami.Units.gridUnit
        implicitHeight: tipColumn.implicitHeight + Kirigami.Units.gridUnit
        ColumnLayout {
            id: tipColumn
            anchors.centerIn: parent
            spacing: 0
            Kirigami.Heading {
                Layout.alignment: Qt.AlignHCenter
                level: 3
                text: root.toolTipMainText
                horizontalAlignment: Text.AlignHCenter
            }
            PlasmaComponents.Label {
                Layout.alignment: Qt.AlignHCenter
                text: root.toolTipSubText
                horizontalAlignment: Text.AlignHCenter
                opacity: 0.75
            }
        }
    }

    // Logo: a theme icon (drawn square by Kirigami.Icon) or a custom image (PreserveAspectFit,
    // so a rectangular logo keeps its ratio).
    component CompactLogo: Item {
        readonly property bool custom: Plasmoid.configuration.compactIconPath !== ""
        Kirigami.Icon {
            anchors.fill: parent
            visible: !parent.custom
            source: parent.custom ? "" : "chronometer"
            roundToIconSize: false
        }
        Image {
            anchors.fill: parent
            visible: parent.custom
            source: parent.custom ? Plasmoid.configuration.compactIconPath : ""
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            asynchronous: true
        }
    }

    // Panel: the time (default) or the icon with a progress ring/bar. A click opens the
    // full view in the standard Plasma popup.
    compactRepresentation: MouseArea {
        id: compactRoot
        readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        // panelDisplay: 0 = time, 1 = icon while idle, then the time once started (running
        // or paused, until reset), 2 = icon with progress.
        readonly property int display: Plasmoid.configuration.panelDisplay
        readonly property bool iconMode: compactRoot.display === 2
                                         || (compactRoot.display === 1 && !root.active)

        onClicked: root.expanded = !root.expanded

        // --- Time mode: digits sized to the panel thickness ---
        QQC2.Label {
            id: panelDigits
            anchors.centerIn: parent
            visible: !compactRoot.iconMode
            text: root.fmt(root.shown)
            font.family: root.digitsFamily
            font.features: root.digitsFeatures
            color: root.digitsColor
            // Horizontal panel: 60 % of its height (the applet widens to fit the text).
            // Vertical panel: the largest size at which the actual text fits the width, so
            // "01:02:03" (stopwatch past an hour) does not overflow, capped at the horizontal rule.
            font.pixelSize: Math.max(6, compactRoot.vertical
                ? Math.min(Math.round(compactRoot.width * 0.6),
                           digitsMetrics.advanceWidth > 0
                           ? Math.floor((compactRoot.width - Kirigami.Units.smallSpacing * 2)
                                        * 100 / digitsMetrics.advanceWidth)
                           : Math.round(compactRoot.width / 3.2))
                : Math.round(compactRoot.height * 0.6))
            // Wheel digit by digit, horizontal panel only: in a vertical panel the text is
            // shrunk to the panel width and a digit is too small to aim at.
            DigitWheel {
                allowed: !compactRoot.vertical && !compactRoot.iconMode
            }
        }
        // Width of the current text at 100 px, to scale it to a vertical panel's width.
        TextMetrics {
            id: digitsMetrics
            font.family: root.digitsFamily
            font.features: root.digitsFeatures
            font.pixelSize: 100
            text: panelDigits.text
        }

        // --- Icon mode: a custom rectangular logo sets the applet ratio (except the ring,
        // which needs a square). Capped so a very wide logo does not make a huge applet.
        readonly property bool customLogo: Plasmoid.configuration.compactIconPath !== ""
        Image {
            id: logoProbe
            source: Plasmoid.configuration.compactIconPath
            visible: false
            asynchronous: true
        }
        readonly property real logoAspect: (customLogo && logoProbe.sourceSize.height > 0)
            ? Math.max(0.25, Math.min(4, logoProbe.sourceSize.width / logoProbe.sourceSize.height))
            : 1
        readonly property bool barMode: Plasmoid.configuration.compactBar
        readonly property real boxAspect: (customLogo && !(root.active && !barMode)) ? logoAspect : 1

        Layout.minimumWidth: !iconMode
            ? (vertical ? Kirigami.Units.iconSizes.small
                        : panelDigits.implicitWidth + Kirigami.Units.smallSpacing * 2)
            : (vertical ? Kirigami.Units.iconSizes.small : Math.round(compactRoot.height * boxAspect))
        Layout.maximumWidth: !iconMode
            ? (vertical ? Infinity : Layout.minimumWidth)
            : (vertical ? Infinity : Math.round(compactRoot.height * boxAspect))
        Layout.minimumHeight: !iconMode
            ? (vertical ? panelDigits.implicitHeight + Kirigami.Units.smallSpacing * 2
                        : Kirigami.Units.iconSizes.small)
            : (vertical ? Math.round(compactRoot.width / boxAspect) : Kirigami.Units.iconSizes.small)
        Layout.maximumHeight: !iconMode
            ? (vertical ? Layout.minimumHeight : Infinity)
            : (vertical ? Math.round(compactRoot.width / boxAspect) : Infinity)

        // Largest square that fits the applet, used to size the ring and the logo.
        readonly property int face: Math.min(width, height)
        // Lone logo while nothing is going on, progress once active.
        readonly property bool bigLogo: !root.active

        // Countdown: time left (empties) or elapsed (fills). Stopwatch: no target, so the
        // ring/bar works like a second hand, one full turn per minute.
        readonly property real progress: root.total > 0
            ? Math.max(0, Math.min(1, root.remaining / root.total)) : 0
        readonly property real sweep: root.elapsed > 0 && root.elapsed % 60 === 0
            ? 1 : (root.elapsed % 60) / 60
        readonly property real fraction: root.chrono
            ? sweep
            : (Plasmoid.configuration.compactRingFill ? (1 - progress) : progress)
        readonly property color trackColor: Kirigami.Theme.textColor
        readonly property color arcColor: root.chrono
            ? Kirigami.Theme.highlightColor
            : (root.remaining <= 0 || root.warnActive) ? root.digitsColor
                                                       : Kirigami.Theme.highlightColor

        // Ring style
        Canvas {
            id: ring
            anchors.fill: parent
            visible: compactRoot.iconMode && root.active && !compactRoot.barMode
            onVisibleChanged: if (visible) requestPaint()
            Component.onCompleted: requestPaint()
            Connections {
                target: compactRoot
                function onFractionChanged() { ring.requestPaint() }
                function onArcColorChanged() { ring.requestPaint() }
                function onTrackColorChanged() { ring.requestPaint() }
            }
            Connections {
                target: Plasmoid.configuration
                function onCompactRingThicknessChanged() { ring.requestPaint() }
            }
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()

            onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                // Inset from the panel edges, then a stroke whose thickness is a % of the
                // remaining diameter.
                var margin = Math.round(Math.min(width, height) * 0.07)
                var size = Math.min(width, height) - margin * 2
                if (size <= 0) return
                var lineW = Math.max(2, Math.round(size * Plasmoid.configuration.compactRingThickness / 100))
                var cx = width / 2
                var cy = height / 2
                var r = size / 2 - lineW / 2
                if (r <= 0) return

                ctx.beginPath()
                ctx.lineWidth = lineW
                ctx.strokeStyle = compactRoot.trackColor
                ctx.globalAlpha = 0.25
                ctx.arc(cx, cy, r, 0, 2 * Math.PI)
                ctx.stroke()

                ctx.globalAlpha = 1.0
                ctx.beginPath()
                ctx.lineWidth = lineW
                ctx.strokeStyle = compactRoot.arcColor
                ctx.lineCap = "round"
                var start = -Math.PI / 2
                ctx.arc(cx, cy, r, start, start + 2 * Math.PI * compactRoot.fraction)
                ctx.stroke()
            }
        }

        CompactLogo {
            anchors.centerIn: parent
            visible: compactRoot.iconMode
                     && (compactRoot.bigLogo
                         || (!compactRoot.barMode && Plasmoid.configuration.compactIconScale > 0))
            width: compactRoot.bigLogo
                   ? Math.round(compactRoot.width * 0.9)
                   : Math.round(compactRoot.face * Plasmoid.configuration.compactIconScale / 100)
            height: compactRoot.bigLogo ? Math.round(compactRoot.height * 0.9) : width
        }

        // Bar style: logo on top, progress bar below
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(compactRoot.face * 0.08)
            visible: compactRoot.iconMode && root.active && compactRoot.barMode
            spacing: Kirigami.Units.smallSpacing

            CompactLogo {
                Layout.alignment: Qt.AlignCenter
                Layout.fillHeight: true
                Layout.fillWidth: true
                Layout.maximumHeight: compactRoot.face * Plasmoid.configuration.compactIconScale / 100
                visible: Plasmoid.configuration.compactIconScale > 0
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignBottom
                implicitHeight: Math.max(3, Math.round(compactRoot.face
                                * Plasmoid.configuration.compactRingThickness / 100))
                radius: height / 2
                color: Qt.rgba(compactRoot.trackColor.r, compactRoot.trackColor.g,
                               compactRoot.trackColor.b, 0.25)
                Rectangle {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width * compactRoot.fraction
                    height: parent.height
                    radius: parent.radius
                    color: compactRoot.arcColor
                }
            }
        }
    }
}
