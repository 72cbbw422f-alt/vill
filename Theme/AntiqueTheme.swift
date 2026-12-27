import SwiftUI

enum AntiqueTheme {
    // Modern heritage palette: deep botanical green, warm ivory and restrained brass.
    static let forest = Color(red: 0.075, green: 0.145, blue: 0.115)
    static let forestLight = Color(red: 0.14, green: 0.235, blue: 0.18)
    static let parchment = Color(red: 0.965, green: 0.936, blue: 0.865)
    static let paper = Color(red: 0.985, green: 0.974, blue: 0.942)
    static let walnut = Color(red: 0.30, green: 0.225, blue: 0.155)
    static let brass = Color(red: 0.70, green: 0.555, blue: 0.315)
    static let ink = Color(red: 0.13, green: 0.15, blue: 0.125)
    static let mutedInk = Color(red: 0.40, green: 0.39, blue: 0.32)

    static func title(_ size: CGFloat) -> Font {
        .system(size: size, weight: .regular, design: .serif)
    }
}

struct PaperBackground: View {
    var body: some View {
        LinearGradient(
            colors: [AntiqueTheme.paper, AntiqueTheme.parchment.opacity(0.42), AntiqueTheme.paper],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}

struct BrassDivider: View {
    var body: some View {
        Rectangle()
            .fill(AntiqueTheme.brass.opacity(0.38))
            .frame(height: 1)
    }
}