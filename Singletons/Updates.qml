pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Number of pending package updates for the pill's download icon.
 *
 * ~/.local/bin/update-count writes a plain integer (repo updates from
 * checkupdates plus AUR updates from yay -Qua) to the cache. The check is
 * deliberately periodic rather than on every render: it hits the network and
 * takes a couple of seconds. The badge can therefore lag behind a fresh
 * update by up to CHECK_INTERVAL, which is the right trade for a glanceable
 * count that costs nothing while the shell is idle.
 */
Singleton {
    id: root

    property int pending: 0
    property bool checking: false

    readonly property string countPath: (Quickshell.env("XDG_CACHE_HOME")
        || (Quickshell.env("HOME") + "/.cache")) + "/ukishima/update-count.txt"

    function reload() {
        var n = parseInt(String(countFile.text()).trim(), 10);
        root.pending = (isNaN(n) || n < 0) ? 0 : n;
    }

    function check() {
        if (checkProc.running)
            return;
        root.checking = true;
        checkProc.running = true;
    }

    FileView {
        id: countFile
        path: root.countPath
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: root.reload()
    }

    /** First check shortly after login, then every 15 minutes. */
    Timer {
        interval: 2000
        running: true
        onTriggered: root.check()
    }

    Timer {
        interval: 15 * 60 * 1000
        repeat: true
        running: true
        onTriggered: root.check()
    }

    Process {
        id: checkProc
        command: [Quickshell.env("HOME") + "/.local/bin/update-count"]

        onExited: {
            root.checking = false;
            root.reload();
        }
    }

    Component.onCompleted: root.reload()
}
