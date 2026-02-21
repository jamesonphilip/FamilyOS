import Foundation

extension Date {
    func formattedDayMonthTime() -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: self)
    }

    func formattedTimeOnly() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: self)
    }

    static func from(timeString: String) -> DateComponents? {
        let pieces = timeString.split(separator: ":")
        guard pieces.count == 2,
              let hour = Int(pieces[0]),
              let minute = Int(pieces[1])
        else {
            return nil
        }
        return DateComponents(hour: hour, minute: minute)
    }
}
