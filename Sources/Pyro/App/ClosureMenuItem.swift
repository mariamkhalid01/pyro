import AppKit

/// A menu item that runs a closure, so menus can be built without selectors.
@MainActor
final class ClosureMenuItem: NSMenuItem {
    private let run: () -> Void

    init(_ title: String, symbol: String? = nil, key: String = "", run: @escaping () -> Void) {
        self.run = run
        super.init(title: title, action: #selector(fire), keyEquivalent: key)
        target = self
        if let symbol { image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) }
    }

    required init(coder: NSCoder) { fatalError("init(coder:) is not used") }

    @objc private func fire() { run() }
}

extension NSMenu {
    @MainActor
    @discardableResult
    func add(_ title: String, symbol: String? = nil, key: String = "", run: @escaping () -> Void) -> NSMenuItem {
        let item = ClosureMenuItem(title, symbol: symbol, key: key, run: run)
        addItem(item)
        return item
    }
}
