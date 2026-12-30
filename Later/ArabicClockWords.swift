// Not part of the app. The Words clock in Arabic: التاسعة وإحدى وأربعون دقيقة.
import Foundation

func arabicClockWords(_ date: Date, calendar: Calendar = .here) -> [String] {
    let hours = ["الثانية عشرة", "الواحدة", "الثانية", "الثالثة", "الرابعة", "الخامسة", "السادسة", "السابعة", "الثامنة", "التاسعة", "العاشرة", "الحادية عشرة"]
    let few = ["", "", "", "ثلاث", "أربع", "خمس", "ست", "سبع", "ثماني", "تسع", "عشر"]
    let teens = ["إحدى", "اثنتا", "ثلاث", "أربع", "خمس", "ست", "سبع", "ثماني", "تسع"]
    let units = ["", "إحدى", "اثنتان", "ثلاث", "أربع", "خمس", "ست", "سبع", "ثمانٍ", "تسع"]
    let tens = ["عشرون", "ثلاثون", "أربعون", "خمسون"]
    let parts = calendar.dateComponents([.hour, .minute], from: date)
    let hour = hours[(parts.hour ?? 0) % 12], minute = parts.minute ?? 0
    switch minute {
    case 0: return [hour, "تمامًا"]
    case 1: return [hour, "ودقيقة"]
    case 2: return [hour, "ودقيقتان"]
    case 3...10: return [hour, "و\(few[minute]) دقائق"]
    case 11...19: return [hour, "و\(teens[minute - 11]) عشرة", "دقيقة"]
    default:
        let ten = "و\(tens[minute / 10 - 2])"
        return minute % 10 == 0 ? [hour, ten, "دقيقة"] : [hour, "و\(units[minute % 10])", ten, "دقيقة"]
    }
}
