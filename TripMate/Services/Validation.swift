import Foundation

enum Validation {
    static let minimumPasswordLength = 8

    static func normalizedEmail(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static var emailPattern: String {
        #"[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,64}"#
    }

    static func isValidEmail(_ value: String) -> Bool {
        NSPredicate(format: "SELF MATCHES %@", emailPattern).evaluate(with: normalizedEmail(value))
    }

    static func isValidPassword(_ value: String) -> Bool {
        guard value.count >= minimumPasswordLength else { return false }
        let hasLetter = value.range(of: "[A-Za-z]", options: .regularExpression) != nil
        let hasNumber = value.range(of: "[0-9]", options: .regularExpression) != nil
        return hasLetter && hasNumber
    }

    static func validateName(_ value: String) -> String? {
        value.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2 ? nil : L10n["validation.name"]
    }

    static func validateEmail(_ value: String) -> String? {
        isValidEmail(value) ? nil : L10n["validation.email"]
    }

    static func validatePassword(_ value: String) -> String? {
        isValidPassword(value) ? nil : L10n["validation.password"]
    }

    static func validateConfirmPassword(_ password: String, _ confirm: String) -> String? {
        password == confirm && !confirm.isEmpty ? nil : L10n["validation.password.match"]
    }

    static func validateTrip(title: String, destination: String, start: Date, end: Date, budget: String) -> String? {
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return L10n["validation.trip.title"] }
        if destination.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return L10n["validation.trip.destination"] }
        if end <= start { return L10n["validation.trip.dates"] }
        guard let parsed = Double(budget.replacingOccurrences(of: ",", with: ".")), parsed >= 0 else {
            return L10n["validation.trip.budget"]
        }
        return nil
    }

    static func validateActivity(title: String, date: Date, time: String) -> String? {
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return L10n["validation.activity.title"] }
        if time.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return L10n["validation.activity.time"] }
        if date.isBeforeToday { return L10n["validation.activity.date"] }
        return nil
    }
}

extension Date {
    var isBeforeToday: Bool {
        Calendar.current.compare(self, to: Date(), toGranularity: .day) == .orderedAscending
    }
}
