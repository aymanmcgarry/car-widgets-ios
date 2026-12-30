// Not part of the app. See README.md in this folder.
// Backdrop.dusk "Desert dusk", rim 0xFFC26B. ClockStyle.words "Words".

extension Backdrop {
    private func drawDusk(_ pen: Pen) {
        pen.fade([0x2A1470, 0x9C2E8C, 0xFF6A4A, 0xFFC26B], from: 0, to: Self.floor)
        pen.light(0xFFE9A8, 0.95, 0.72, 0.43, 0.34)
        pen.dot(0.72, 0.43, 0.085, 0xFFF3CF)
        pen.shape([(0, 0.64), (0, 0.5), (0.1, 0.5), (0.13, 0.43), (0.27, 0.43), (0.3, 0.5), (0.44, 0.53), (0.52, 0.6), (1, 0.6), (1, 0.64)], 0x7A2468)
        pen.shape([(0, 0.64), (0, 0.585), (0.2, 0.56), (0.42, 0.6), (0.66, 0.565), (0.84, 0.6), (1, 0.57), (1, 0.64)], 0x4A1650)
        pen.fade([0x5E1D4E, 0x1E0C32], from: Self.floor, to: 1)
        pen.light(0xFFB05A, 0.5, 0.72, 0.66, 0.45, tall: 0.22)
    }
}

/// The time in words, one line each: nine, forty, one.
func clockWords(_ date: Date, calendar: Calendar = .here) -> [String] {
    let small = ["twelve", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
                 "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
    let parts = calendar.dateComponents([.hour, .minute], from: date)
    let hour = small[(parts.hour ?? 0) % 12], minute = parts.minute ?? 0
    switch minute {
    case 0: return [hour, "o’clock"]
    case 1...9: return [hour, "oh", small[minute]]
    case 10...19: return [hour, small[minute]]
    default:
        let tens = ["twenty", "thirty", "forty", "fifty"][minute / 10 - 2]
        return minute % 10 == 0 ? [hour, tens] : [hour, tens, small[minute % 10]]
    }
}

/* In ClockFace:
            case .words:
                let words = clockWords(date)
                VStack(alignment: .leading, spacing: -side * 0.02) {
                    ForEach(words.indices, id: \.self) { line in
                        Text(words[line]).foregroundStyle(line == 0 ? AnyShapeStyle(Color.ink) : AnyShapeStyle(glow.gradient))
                    }
                }
                .font(.soraFixed(side * 0.2, .bold)).lineLimit(1).minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, alignment: .leading).padding(side * 0.09)
*/

/* In RulesTests:
    func testTheTimeInWords() {
        func words(_ hour: Int, _ minute: Int) -> String { clockWords(date(2027, 4, 2, hour, minute), calendar: calendar).joined(separator: " ") }
        XCTAssertEqual(words(9, 41), "nine forty one")
        XCTAssertEqual(words(0, 0), "twelve o’clock")
        XCTAssertEqual(words(13, 5), "one oh five")
        XCTAssertEqual(words(23, 13), "eleven thirteen")
        XCTAssertEqual(words(12, 30), "twelve thirty")
    }
*/
