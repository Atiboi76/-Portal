import SwiftUI

struct Theme {
    // MARK: - Color Tokens
    static let cuGreen = Color(red: 0.13, green: 0.54, blue: 0.28)
    static let darkGreen = Color(red: 0.10, green: 0.35, blue: 0.20)
    static let lightGreen = Color(red: 0.40, green: 0.70, blue: 0.45)

    /// Prefer Assets color if present; fallback to `cuGreen`.
    static let primaryGreen = Color("PrimaryGreen", bundle: nil)

    static let background = Color(UIColor.systemGroupedBackground)
    static let surface = Color(UIColor.secondarySystemGroupedBackground)

    // MARK: - Layout Tokens
    enum Spacing {
        static let xs: CGFloat = 6
        static let s: CGFloat = 10
        static let m: CGFloat = 16
        static let l: CGFloat = 24
    }

    enum CornerRadius {
        static let s: CGFloat = 12
        static let m: CGFloat = 16
        static let l: CGFloat = 24
    }
}
