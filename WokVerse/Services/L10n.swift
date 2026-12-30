import Foundation

enum L10n {
    static func tr(_ key: String) -> String {
        NSLocalizedString(key, tableName: "Localizable", bundle: .main, value: key, comment: "")
    }

    static func format(_ key: String, _ args: CVarArg...) -> String {
        let template = tr(key)
        return String(format: template, locale: Locale.current, arguments: args)
    }
}
