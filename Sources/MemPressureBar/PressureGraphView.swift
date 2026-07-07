import AppKit

/// Larger history graph shown inside the dropdown menu.
final class PressureGraphView: NSView {
    var samples: [PressureSample] = [] {
        didSet { needsDisplay = true }
    }
    var capacity: Int = 30

    override func draw(_ dirtyRect: NSRect) {
        let background = NSBezierPath(roundedRect: bounds, xRadius: 6, yRadius: 6)
        NSColor.gray.withAlphaComponent(0.12).setFill()
        background.fill()

        let inset = bounds.insetBy(dx: 4, dy: 4)
        let barWidth = inset.width / CGFloat(capacity)
        let count = samples.count
        for (index, sample) in samples.enumerated() {
            let x = inset.maxX - CGFloat(count - index) * barWidth
            let height = max(2, inset.height * CGFloat(sample.percent) / 100)
            sample.level.color.setFill()
            NSRect(x: x + 1, y: inset.minY, width: barWidth - 2, height: height).fill()
        }

        if let current = samples.last {
            let text = "\(current.percent)%" as NSString
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 15, weight: .semibold),
                .foregroundColor: NSColor.labelColor,
            ]
            let textSize = text.size(withAttributes: attributes)
            text.draw(
                at: NSPoint(x: inset.minX + 4, y: inset.maxY - textSize.height),
                withAttributes: attributes
            )
        }
    }
}
