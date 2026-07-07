import AppKit

enum SparklineRenderer {
    /// Renders the menu bar sparkline: one vertical bar per sample,
    /// newest at the right, colored by that sample's pressure level.
    static func image(samples: [PressureSample], capacity: Int, size: NSSize) -> NSImage {
        NSImage(size: size, flipped: false) { rect in
            NSColor.gray.withAlphaComponent(0.35).setFill()
            NSRect(x: 0, y: 0, width: rect.width, height: 1).fill()

            let barWidth = rect.width / CGFloat(capacity)
            let count = samples.count
            for (index, sample) in samples.enumerated() {
                let x = rect.width - CGFloat(count - index) * barWidth
                let height = max(1.5, (rect.height - 1) * CGFloat(sample.percent) / 100)
                sample.level.color.setFill()
                NSRect(x: x + 0.5, y: 1, width: barWidth - 1, height: height).fill()
            }
            return true
        }
    }
}
