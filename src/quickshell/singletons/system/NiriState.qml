pragma Singleton
import QtQuick
import Quickshell.Io
import Quickshell
import "../../"

CompositorStateBase {
    id: root

    property var existingMap: ({})
    property int maxWorkspaceIndex: 0
    property var windowsMap: ({})
    property var workspacesMap: ({})
    signal windowsUpdated()

    property var keyboardLayouts: []
    property int keyboardLayoutIndex: 0
    property bool keyboardReady: false
    readonly property string keyboardLayout: (keyboardLayouts && keyboardLayouts.length > keyboardLayoutIndex && keyboardLayouts[keyboardLayoutIndex]) ? keyboardLayouts[keyboardLayoutIndex] : ""
    readonly property string shortKeyboardLayout: keyboardLayout ? keyboardLayout.substring(0, 2).toUpperCase() : "US"

    watching: Compositor.name === "niri" && active

    // Niri publishes the initial lists and subsequent changes on one connection.
    Socket {
        id: stream
        path: Quickshell.env("NIRI_SOCKET") || ""
        connected: root.watching && path !== ""
        property bool receivedWindows: false
        property bool receivedSpaces: false
        property bool receivedLayouts: false
        onConnectedChanged: {
            receivedWindows = receivedSpaces = receivedLayouts = false;
            if (connected) {
                write(JSON.stringify("EventStream") + "\n");
                flush();
            }
        }
        parser: SplitParser {
            onRead: line => {
                if (!line) return;
                const e = JSON.parse(line);
                if (e.KeyboardLayoutsChanged) {
                    const layouts = e.KeyboardLayoutsChanged.keyboard_layouts;
                    stream.receivedLayouts = true;
                    root.keyboardLayouts = layouts.names;
                    root.keyboardLayoutIndex = layouts.current_idx;
                    root.keyboardReady = true;
                    return;
                }
                if (e.KeyboardLayoutSwitched) {
                    root.keyboardLayoutIndex = e.KeyboardLayoutSwitched.idx;
                    return;
                }
                if (e.WindowsChanged) {
                    const windows = {};
                    for (const w of e.WindowsChanged.windows) windows[w.id] = w;
                    stream.receivedWindows = true;
                    root.windowsMap = windows;
                } else if (e.WorkspacesChanged) {
                    const spaces = {};
                    for (const ws of e.WorkspacesChanged.workspaces) spaces[ws.id] = ws;
                    stream.receivedSpaces = true;
                    root.workspacesMap = spaces;
                } else if (e.WindowOpenedOrChanged) {
                    const w = e.WindowOpenedOrChanged.window;
                    const old = root.windowsMap[w.id];
                    if (old && old.title === w.title && old.app_id === w.app_id
                            && old.workspace_id === w.workspace_id && old.is_focused === w.is_focused) return;
                    root.windowsMap = Object.assign({}, root.windowsMap, { [w.id]: w });
                } else if (e.WindowClosed) {
                    const windows = Object.assign({}, root.windowsMap);
                    delete windows[e.WindowClosed.id];
                    root.windowsMap = windows;
                } else if (e.WindowFocusChanged) {
                    const windows = Object.assign({}, root.windowsMap);
                    for (const id in windows)
                        windows[id] = Object.assign({}, windows[id], {is_focused: windows[id].id === e.WindowFocusChanged.id});
                    root.windowsMap = windows;
                } else if (e.WorkspaceActivated) {
                    const event = e.WorkspaceActivated;
                    const spaces = Object.assign({}, root.workspacesMap);
                    const target = spaces[event.id];
                    if (!target) return;
                    for (const id in spaces) {
                        const ws = spaces[id];
                        spaces[id] = Object.assign({}, ws, {
                            is_focused: event.focused ? ws.id === event.id : ws.is_focused,
                            is_active: ws.output === target.output ? ws.id === event.id : ws.is_active
                        });
                    }
                    root.workspacesMap = spaces;
                } else if (e.WorkspaceActiveWindowChanged) {
                    const event = e.WorkspaceActiveWindowChanged;
                    const ws = root.workspacesMap[event.workspace_id];
                    if (!ws) return;
                    root.workspacesMap = Object.assign({}, root.workspacesMap, {
                        [ws.id]: Object.assign({}, ws, {active_window_id: event.active_window_id})
                    });
                } else return;
                root.windowsUpdated();
            }
        }
    }

    onCoreState: state => {
        let ws = state.workspaces || {};
        root.applyWorkspaces(ws);
        root.assign("existingMap", ws.existingMap || {});
        if (ws.maxWorkspaceIndex !== undefined && root.maxWorkspaceIndex !== ws.maxWorkspaceIndex) root.maxWorkspaceIndex = ws.maxWorkspaceIndex;
        let workspacesChanged = !stream.receivedSpaces && root.assign("workspacesMap", ws.map || {});
        let windowsChanged = !stream.receivedWindows && root.assign("windowsMap", state.windows || {});
        if (workspacesChanged || windowsChanged) root.windowsUpdated();
        if (!stream.receivedLayouts && state.keyboard) {
            root.assign("keyboardLayouts", state.keyboard.layouts || []);
            if (root.keyboardLayoutIndex !== state.keyboard.index) root.keyboardLayoutIndex = state.keyboard.index || 0;
            root.keyboardReady = true;
        }
    }
}
