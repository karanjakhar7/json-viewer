import AppKit
import WebKit
import UniformTypeIdentifiers

let viewerName = "JSON Viewer Search"

@MainActor
final class Viewer: NSObject, NSWindowDelegate, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    let window: NSWindow
    let web: WKWebView
    private let page = Bundle.main.url(forResource: "Viewer", withExtension: "html")!
    private var initialText: String?
    private var pendingFiles: [(String, String)] = []
    private var loaded = false
    private weak var owner: Application?

    init(owner: Application, text: String?, title: String) {
        self.owner = owner
        initialText = text
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        web = WKWebView(frame: .zero, configuration: configuration)
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1060, height: 680),
                          styleMask: [.titled, .closable, .resizable, .miniaturizable],
                          backing: .buffered, defer: false)
        super.init()
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.title = title
        window.contentMinSize = NSSize(width: 640, height: 410)
        window.contentView = web
        window.delegate = self
        window.center()
        web.navigationDelegate = self
        web.uiDelegate = self
        configuration.userContentController.add(self, name: "openDocument")
        configuration.userContentController.add(self, name: "copyText")
        web.loadFileURL(page, allowingReadAccessTo: page)
    }

    func windowWillClose(_ notification: Notification) {
        web.configuration.userContentController.removeScriptMessageHandler(forName: "openDocument")
        web.configuration.userContentController.removeScriptMessageHandler(forName: "copyText")
        owner?.viewers.removeAll { $0 === self }
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        decisionHandler(action.request.url == page && action.targetFrame?.isMainFrame == true ? .allow : .cancel)
    }

    func openTab(_ text: String, name: String) {
        guard loaded else { pendingFiles.append((text,name)); return }
        web.callAsyncJavaScript("openDocument(input, label)", arguments: ["input":text, "label":name], in: nil, in: .page) { [weak self] result in
            if case .failure = result { self?.warn("Could not load the document. Its original file is unchanged.") }
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loaded = true
        if let text = initialText {
            openTab(text, name: window.title)
            initialText = nil
            window.title = viewerName
        }
        for (text, name) in pendingFiles { openTab(text, name: name) }
        pendingFiles.removeAll()
        web.evaluateJavaScript("raw.focus()")
        window.makeFirstResponder(web)
    }

    private func warn(_ message: String) {
        let alert = NSAlert()
        alert.messageText = message
        alert.beginSheetModal(for: window)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        warn("The viewer stopped. Open a new window to continue.")
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor (Bool) -> Void) {
        let alert = NSAlert()
        alert.messageText = message
        alert.addButton(withTitle: "Replace")
        alert.addButton(withTitle: "Cancel")
        alert.beginSheetModal(for: window) { completionHandler($0 == .alertFirstButtonReturn) }
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, message.webView === web, web.url?.absoluteURL == page.absoluteURL else { return }
        if message.name == "openDocument" { owner?.open() }
        if message.name == "copyText", let text = message.body as? String {
            NSPasteboard.general.clearContents()
            let ok = NSPasteboard.general.setString(text, forType: .string)
            web.evaluateJavaScript(ok ? "notify('Copied')" : "notify('Clipboard unavailable')")
        }
    }
}

@MainActor
final class Application: NSObject, NSApplicationDelegate {
    var viewers: [Viewer] = []
    var cascade = NSPoint.zero
    var front: Viewer? { viewers.first { $0.window.isKeyWindow } }

    func show(_ text: String? = nil, title: String = viewerName) {
        let viewer = Viewer(owner: self, text: text, title: title)
        if !viewers.isEmpty { cascade = viewer.window.cascadeTopLeft(from: cascade) }
        else { cascade = NSPoint(x: viewer.window.frame.minX+20, y: viewer.window.frame.maxY-20) }
        viewers.append(viewer)
        viewer.window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        if viewers.isEmpty { show() }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if viewers.isEmpty { show() }
        return true
    }
    func application(_ sender: NSApplication, open urls: [URL]) {
        var destination = front ?? viewers.last
        for url in urls where url.isFileURL {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                let attributes = try url.resourceValues(forKeys: [.fileSizeKey,.isRegularFileKey])
                guard attributes.isRegularFile == true, (attributes.fileSize ?? Int.max) <= 16*1024*1024 else {
                    throw CocoaError(.fileReadTooLarge)
                }
                let data = try Data(contentsOf: url)
                guard var text = String(data: data, encoding: .utf8) else { throw CocoaError(.fileReadInapplicableStringEncoding) }
                if text.first == "\u{FEFF}" { text.removeFirst() }
                if let viewer = destination {
                    viewer.openTab(text, name: url.lastPathComponent)
                    viewer.window.makeKeyAndOrderFront(nil)
                } else {
                    show(text, title: url.lastPathComponent)
                    destination = viewers.last
                }
            } catch {
                let alert = NSAlert()
                alert.messageText = "Could not open "+url.lastPathComponent
                alert.informativeText = "Choose a UTF-8 JSON file up to 16 MiB. "+error.localizedDescription
                alert.runModal()
            }
        }
    }
    @objc func open() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json,.plainText]
        panel.allowsMultipleSelection = true
        if panel.runModal() == .OK { application(NSApp,open:panel.urls) }
    }
    @objc func newWindow() { show() }
    @objc func newTab() {
        if let viewer = front { viewer.web.evaluateJavaScript("newTab()") }
        else { show() }
    }
    @objc func closeTab() {
        guard let viewer = front else { return }
        viewer.web.evaluateJavaScript("closeOrWindow()") { [weak viewer] result, error in
            if error == nil, result as? Bool == true { viewer?.window.performClose(nil) }
        }
    }
    @objc func cycleTab(_ sender: NSMenuItem) {
        front?.web.evaluateJavaScript(sender.tag == 1 ? "switchTab(1)" : "switchTab(-1)")
    }
    @objc func find(_ item: NSMenuItem) {
        let actions = ["findCommand('f')", "focusSearch(false)", "findCommand('g')", "findCommand('g',true)"]
        front?.web.evaluateJavaScript(actions[item.tag])
    }
    func menus() {
        let bar = NSMenu()
        func menu(_ title: String) -> NSMenu {
            let m = NSMenu(title: title)
            let item = NSMenuItem()
            bar.addItem(item)
            item.submenu = m
            return m
        }
        let app = menu(viewerName)
        app.addItem(withTitle:"About "+viewerName,action:#selector(NSApplication.orderFrontStandardAboutPanel(_:)),keyEquivalent:"")
        app.addItem(.separator())
        app.addItem(withTitle:"Hide "+viewerName,action:#selector(NSApplication.hide(_:)),keyEquivalent:"h")
        app.addItem(withTitle:"Quit "+viewerName,action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        let file = menu("File")
        file.addItem(withTitle:"New Tab",action:#selector(newTab),keyEquivalent:"t").target = self
        file.addItem(withTitle:"New Window",action:#selector(newWindow),keyEquivalent:"n").target = self
        file.addItem(withTitle:"Open…",action:#selector(open),keyEquivalent:"o").target = self
        file.addItem(withTitle:"Close Tab",action:#selector(closeTab),keyEquivalent:"w").target = self
        file.addItem(withTitle:"Close Window",action:#selector(NSWindow.performClose(_:)),keyEquivalent:"W")
        let edit = menu("Edit")
        for (name,selector,key) in [("Undo","undo:","z"),("Redo","redo:","Z"),("Cut","cut:","x"),
                                    ("Copy","copy:","c"),("Paste","paste:","v"),("Select All","selectAll:","a")] {
            edit.addItem(withTitle:name,action:NSSelectorFromString(selector),keyEquivalent:key)
        }
        edit.addItem(.separator())
        for (i,pair) in [("Find…","f"),("Find in Tree…","F"),("Find Next","g"),("Find Previous","G")].enumerated() {
            let item = edit.addItem(withTitle:pair.0,action:#selector(find(_:)),keyEquivalent:pair.1)
            item.tag = i
            item.target = self
        }
        let win = menu("Window")
        for (label,key,tag) in [("Next Tab","]",1),("Previous Tab","[",-1)] {
            let item = win.addItem(withTitle:label,action:#selector(cycleTab(_:)),keyEquivalent:key)
            item.target = self
            item.keyEquivalentModifierMask = [.command,.shift]
            item.tag = tag
        }
        win.addItem(withTitle:"Minimize",action:#selector(NSWindow.performMiniaturize(_:)),keyEquivalent:"m")
        win.addItem(withTitle:"Zoom",action:#selector(NSWindow.performZoom(_:)),keyEquivalent:"")
        NSApp.windowsMenu = win
        NSApp.mainMenu = bar
    }
}
let app = NSApplication.shared
let delegate = Application()
app.setActivationPolicy(.regular)
app.delegate = delegate
delegate.menus()
app.run()
