import Foundation

extension AppLocale {
    /// The app and widget use the saved in-app language, independently of the system language.
    public func localizedCopy(_ key: String, fallback: String, bundle: Bundle = .main) -> String {
        guard let path = bundle.path(forResource: rawValue, ofType: "lproj"),
            let localization = Bundle(path: path)
        else { return fallback }
        return localization.localizedString(forKey: key, value: fallback, table: nil)
    }
}
