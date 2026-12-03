import QtQuick

// The real numbers behind the fake POST.
//
// A small service writes the facts just before the display manager starts (see
// tools/coldboot-hwinfo.sh) in two shapes, because Qt will not always let QML
// read a local file:
//
//   hwinfo.qml   a QtObject with the facts on it, loaded as a component. This
//                is the one that works everywhere.
//   hwinfo.json  the same data, read with XMLHttpRequest. Needs
//                QML_XHR_ALLOW_FILE_READ=1 in the greeter's environment, which
//                Qt 6 requires for any local file.
//
// If neither is there -- another distribution, a theme copied by hand, a
// greeter that cannot read /run -- the screen falls back to what the greeter
// itself knows, which is still real: host name, video mode, users, the clock.
QtObject {
    id: hw

    property string qmlSource: "file:///run/coldboot/hwinfo.qml"
    property string jsonSource: "file:///run/coldboot/hwinfo.json"
    property var data: ({})
    property bool loaded: false

    function has(key) {
        return loaded && data[key] !== undefined && data[key] !== null && data[key] !== "";
    }
    function str(key, fallback) {
        return has(key) ? String(data[key]) : (fallback === undefined ? "" : fallback);
    }
    function num(key, fallback) {
        var v = has(key) ? Number(data[key]) : NaN;
        return isNaN(v) ? fallback : v;
    }
    function list(key) {
        var v = loaded ? data[key] : null;
        return (v && v.length !== undefined) ? v : [];
    }

    function loadComponent() {
        if (!qmlSource) return false;
        var comp = Qt.createComponent(qmlSource, Component.PreferSynchronous);
        if (comp.status !== Component.Ready) {
            if (comp.status === Component.Error) console.warn("coldboot:", comp.errorString());
            return false;
        }
        var obj = comp.createObject(hw);
        if (!obj || !obj.data) return false;
        hw.data = obj.data;
        hw.loaded = true;
        obj.destroy();
        return true;
    }

    function loadJson() {
        if (!jsonSource) return false;
        var xhr = new XMLHttpRequest();
        try {
            // Synchronous on purpose: it is a few hundred bytes off a tmpfs,
            // and the POST sequence wants it before it prints its first line.
            xhr.open("GET", hw.jsonSource, false);
            xhr.send();
        } catch (e) {
            return false;
        }
        if (!xhr.responseText || xhr.responseText.length === 0) return false;
        try {
            hw.data = JSON.parse(xhr.responseText);
            hw.loaded = true;
            return true;
        } catch (e2) {
            console.warn("coldboot: hwinfo is not valid JSON -", e2);
            return false;
        }
    }

    function load() {
        if (loadComponent()) return;
        if (loadJson()) return;
        console.warn("coldboot: no hardware facts at", qmlSource, "or", jsonSource,
                     "- falling back to what the greeter knows");
    }

    Component.onCompleted: load()
}
