import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let historyCapacity = 30
    private static let sampleInterval: TimeInterval = 2
    private static let statusItemWidth: CGFloat = 64

    private var statusItem: NSStatusItem!
    private var history = PressureHistory(capacity: AppDelegate.historyCapacity)
    private var timer: Timer?
    private var pressureSource: DispatchSourceMemoryPressure?

    private let graphView = PressureGraphView(frame: NSRect(x: 0, y: 0, width: 240, height: 60))
    private let pressureInfoItem = NSMenuItem()
    private let freeInfoItem = NSMenuItem()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: Self.statusItemWidth)
        statusItem.menu = buildMenu()

        tick()
        timer = Timer.scheduledTimer(withTimeInterval: Self.sampleInterval, repeats: true) { [weak self] _ in
            self?.tick()
        }

        // React immediately when the kernel signals a pressure transition,
        // so spikes show up without waiting for the next poll.
        let source = DispatchSource.makeMemoryPressureSource(eventMask: [.warning, .critical], queue: .main)
        source.setEventHandler { [weak self] in
            self?.tick()
        }
        source.resume()
        pressureSource = source
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()

        let graphItem = NSMenuItem()
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 264, height: 68))
        graphView.frame = NSRect(x: 12, y: 4, width: 240, height: 60)
        graphView.capacity = Self.historyCapacity
        container.addSubview(graphView)
        graphItem.view = container
        menu.addItem(graphItem)

        pressureInfoItem.isEnabled = false
        freeInfoItem.isEnabled = false
        menu.addItem(pressureInfoItem)
        menu.addItem(freeInfoItem)

        menu.addItem(.separator())
        let quitItem = NSMenuItem(
            title: "Quit MemPressureBar",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        menu.addItem(quitItem)

        return menu
    }

    private func tick() {
        let sample = MemoryPressureSampler.sample()
        history.append(sample)

        statusItem.button?.image = SparklineRenderer.image(
            samples: history.samples,
            capacity: Self.historyCapacity,
            size: NSSize(width: Self.statusItemWidth - 2, height: 16)
        )
        statusItem.button?.toolTip = "Memory pressure: \(sample.percent)% (\(sample.level.name))"

        graphView.samples = history.samples
        pressureInfoItem.title = "Pressure: \(sample.percent)% (\(sample.level.name))"
        freeInfoItem.title = "Memory available: \(100 - sample.percent)%"
    }
}
