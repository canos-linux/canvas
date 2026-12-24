pragma Singleton
import Quickshell
import Quickshell.Services.Notifications
import QtQuick
import "../core"

Singleton {
    id: root
    property var history: []
    property bool enabled: false
    property int counter: 0
    property var objects: ({})
    property real now: Date.now()
    signal posted(var entry)

    // per app: "on" | "quiet" (only in the list) | "off"
    readonly property var modes: { try { return JSON.parse(Config.opt.notifApps) || {} } catch (e) { return {} } }
    readonly property var seen: { try { return JSON.parse(Config.opt.notifSeen) || [] } catch (e) { return [] } }
    function modeOf(app) { return modes[app] || "on" }
    function setMode(app, m) {
        const o = Object.assign({}, modes)
        if (m === "on") delete o[app]
        else o[app] = m
        Config.opt.notifApps = JSON.stringify(o)
        if (m === "off") clearApp(app)
        note(app)
    }
    function note(app) {
        if (!app || seen.indexOf(app) !== -1) return
        Config.opt.notifSeen = JSON.stringify([app].concat(seen).slice(0, 30))
    }

    // remind later: kept in the settings, so it also works after a restart
    readonly property var later: { try { return JSON.parse(Config.opt.notifLater) || [] } catch (e) { return [] } }
    onLaterChanged: laterTimer.arm()
    function snooze(e, at) {
        while (later.some(l => l.at === at)) at++
        Config.opt.notifLater = JSON.stringify(later.concat([{ app: e.app, title: e.title, body: e.body, icon: e.icon.indexOf("image://") === 0 ? "" : e.icon, at: at }]))
        remove(e.uid)
    }
    function unsnooze(at) { Config.opt.notifLater = JSON.stringify(later.filter(l => l.at !== at)) }
    Timer {
        id: laterTimer
        // at most an hour, so a suspended computer catches up quickly
        function arm() {
            stop()
            if (root.later.length === 0) return
            const next = Math.min.apply(null, root.later.map(l => l.at))
            interval = Math.max(500, Math.min(3600000, next - Date.now()))
            start()
        }
        onTriggered: {
            const due = root.later.filter(l => l.at <= Date.now() + 500)
            if (due.length > 0) {
                Config.opt.notifLater = JSON.stringify(root.later.filter(l => l.at > Date.now() + 500))
                for (const l of due) IslandState.show(root.make(l.app, l.title, l.body, { icon: l.icon || "" }), true)
            } else arm()
        }
    }

    // apps with several notifications are one stack until you open it
    property var opened: ({})
    function toggleApp(app) {
        const o = Object.assign({}, opened)
        o[app] = !o[app]
        opened = o
    }
    function countOf(app) { return history.filter(e => e.app === app).length }
    readonly property var stacked: {
        const had = {}
        return sorted.filter(e => {
            if (opened[e.app] || !had[e.app]) { had[e.app] = true; return true }
            return false
        })
    }

    // newest app group first, newest entry first inside a group
    readonly property var sorted: {
        const order = []
        for (const e of history) if (order.indexOf(e.app) === -1) order.push(e.app)
        let out = []
        for (const a of order) out = out.concat(history.filter(e => e.app === a))
        return out
    }

    function make(app, title, body, extra) {
        counter++
        const e = { uid: counter, app: app || "System", title: title || "", body: body || "", time: Date.now(),
                    icon: "", image: "", actions: [], hasDefault: false, reply: false, replyHint: "", urgent: false }
        for (const k in extra) e[k] = extra[k]
        const list = history.slice()
        list.unshift(e)
        history = list.slice(0, 50)
        return e
    }

    function add(app, title, body) {
        return make(app, title, body, {})
    }

    // notification from Canvas itself; actions: [{ id, text, run }]
    function addLocal(app, title, body, actions) {
        return make(app, title, body, { actions: actions, local: true })
    }

    function drop(uid) {
        const n = objects[uid]
        if (n) {
            try { n.dismiss() } catch (x) {}
            delete objects[uid]
        }
    }

    function remove(uid) {
        drop(uid)
        history = history.filter(e => e.uid !== uid)
    }

    function clearApp(app) {
        for (const e of history) if (e.app === app) drop(e.uid)
        history = history.filter(e => e.app !== app)
    }

    function clear() {
        for (const e of history) drop(e.uid)
        history = []
    }

    function invoke(uid, id) {
        const own = history.find(e => e.uid === uid && e.local)
        if (own) {
            const act = own.actions.find(x => x.id === id)
            remove(uid)
            if (act) act.run()
            IslandState.expandedScreen = ""
            return
        }
        const n = objects[uid]
        if (!n) return
        const a = n.actions.find(x => x.identifier === id)
        if (a) a.invoke()
        if (!n.resident) remove(uid)
    }

    function reply(uid, text) {
        const n = objects[uid]
        if (!n || text === "") return
        n.sendInlineReply(text)
        remove(uid)
    }

    function ago(t) {
        const m = Math.floor((root.now - t) / 60000)
        return m < 1 ? Lang.t.now : m < 60 ? Lang.t.minAgo.replace("%1", m) : Qt.formatTime(new Date(t), Config.timeFmt)
    }

    function iconSource(icon) {
        if (!icon) return ""
        if (icon.startsWith("/") || icon.indexOf("://") !== -1) return icon
        return Quickshell.iconPath(icon, true)
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.now = Date.now()
    }

    LazyLoader {
        active: root.enabled

        NotificationServer {
            bodySupported: true
            actionsSupported: true
            imageSupported: true
            inlineReplySupported: true
            onNotification: n => {
                const mode = root.modeOf(n.appName || "System")
                root.note(n.appName || "System")
                if (mode === "off") return
                n.tracked = true
                root.now = Date.now()
                const acts = n.actions.map(a => ({ id: a.identifier, text: a.text }))
                const e = root.make(n.appName, n.summary, n.body, {
                    icon: n.appIcon || "",
                    image: n.image || "",
                    actions: acts.filter(a => a.id !== "default" && a.text !== ""),
                    hasDefault: acts.some(a => a.id === "default"),
                    reply: n.hasInlineReply,
                    replyHint: n.inlineReplyPlaceholder || "",
                    urgent: n.urgency === NotificationUrgency.Critical
                })
                root.objects[e.uid] = n
                if (mode !== "quiet" || e.urgent) root.posted(e)
            }
        }
    }
}
