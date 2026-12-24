// Swipes and taps on the simulated car screen, using the Mac's mouse.
import CoreGraphics
import Foundation

func post(_ type: CGEventType, _ x: Double, _ y: Double) {
    CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: CGPoint(x: x, y: y), mouseButton: .left)?.post(tap: .cghidEventTap)
    usleep(15_000)
}
let n = CommandLine.arguments.dropFirst().compactMap(Double.init)
post(.mouseMoved, n[0], n[1]); post(.leftMouseDown, n[0], n[1])
if n.count == 4 {
    for step in 1...20 { post(.leftMouseDragged, n[0] + (n[2] - n[0]) * Double(step) / 20, n[1] + (n[3] - n[1]) * Double(step) / 20) }
    post(.leftMouseUp, n[2], n[3])
} else {
    usleep(80_000); post(.leftMouseUp, n[0], n[1])
}
