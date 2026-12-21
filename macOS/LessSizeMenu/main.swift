import AppKit

@MainActor
final class MenuController: NSObject, NSMenuDelegate, NSApplicationDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu(title: "Less Size")
    private let field = NSTextField(wrappingLabelWithString: "")
    private var images: [MenuIcon: NSImage] = [:]
    private lazy var session = Session(
        read: Reader(executable: FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".local/bin/less_size")).read
    ) { [weak self] in self?.display($0) }

    func applicationDidFinishLaunching(_ notification: Notification) {
        for icon in MenuIcon.allCases { images[icon] = load(icon) }
        item.button?.imagePosition = .imageOnly
        field.isSelectable = false
        field.preferredMaxLayoutWidth = 296
        field.lineBreakMode = .byCharWrapping
        let row = NSMenuItem()
        row.view = NSView()
        row.view?.addSubview(field)
        menu.addItem(row)
        menu.delegate = self
        item.menu = menu
        session.start()
    }

    func menuWillOpen(_ menu: NSMenu) { session.refresh() }
    func applicationWillTerminate(_ notification: Notification) { session.stop() }

    private func load(_ icon: MenuIcon) -> NSImage? {
        let size = NSSize(width: 16, height: 16)
        let image = NSImage(size: size)
        for suffix in ["", "@2x"] {
            guard let url = Bundle.main.url(forResource: icon.rawValue + suffix, withExtension: "png"),
                  let data = try? Data(contentsOf: url), let rep = NSBitmapImageRep(data: data) else { return nil }
            rep.size = size
            image.addRepresentation(rep)
        }
        image.isTemplate = true
        image.accessibilityDescription = icon.label
        return image
    }

    private func display(_ state: Session.Display) {
        let icon = state.icon
        if let button = item.button, button.toolTip != icon.label {
            button.image = images[icon] ?? NSImage(systemSymbolName: "questionmark.circle", accessibilityDescription: icon.label)
            button.toolTip = icon.label
            button.setAccessibilityLabel("Less Size: " + icon.label)
        }
        let lines = state.lines
        guard field.stringValue != lines.joined(separator: "\n") else { return }
        let value = NSMutableAttributedString()
        for (i, line) in lines.enumerated() {
            value.append(NSAttributedString(string: (i == 0 ? "" : "\n") + line, attributes: [
                .font: NSFont.systemFont(ofSize: i == 2 ? 11 : 13, weight: i == 1 ? .semibold : .regular),
                .foregroundColor: i == 2 ? NSColor.secondaryLabelColor : NSColor.labelColor
            ]))
        }
        field.attributedStringValue = value
        field.setAccessibilityLabel(lines.joined(separator: "\n"))
        let height = ceil(field.fittingSize.height)
        field.frame = NSRect(x: 14, y: 5, width: 296, height: height)
        field.superview?.setFrameSize(NSSize(width: 324, height: height + 10))
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let controller = MenuController()
    app.delegate = controller
    withExtendedLifetime(controller) { app.run() }
}
