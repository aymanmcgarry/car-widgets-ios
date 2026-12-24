import Foundation

enum Links {
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!

    // PLACEHOLDERS. Both must be filled in before the App Store. They wait on the owner's company name and website.
    // While they are empty, the app hides "Email us" and the link to the full policy.
    /// The contact address, as "mailto:name@example.com".
    static let support: URL? = nil
    /// The public privacy page.
    static let privacyPage: URL? = nil
}
