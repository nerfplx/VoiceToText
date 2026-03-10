import SwiftUI

enum AppTheme {

    static let backgroundGradient = LinearGradient(
        colors: [
            Color(red: 0.08, green: 0.05, blue: 0.18),
            Color(red: 0.15, green: 0.08, blue: 0.30),
            Color(red: 0.20, green: 0.10, blue: 0.38),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let accentGradient = LinearGradient(
        colors: [Color(red: 0.6, green: 0.2, blue: 1.0), Color(red: 0.4, green: 0.1, blue: 0.8)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let bottomBarGradient = LinearGradient(
        colors: [
            Color(red: 0.10, green: 0.06, blue: 0.22).opacity(0.95),
            Color(red: 0.15, green: 0.08, blue: 0.30).opacity(0.98),
        ],
        startPoint: .top,
        endPoint: .bottom
    )

    static let accent       = Color(red: 0.55, green: 0.20, blue: 0.95)
    static let accentLight  = Color(red: 0.70, green: 0.40, blue: 1.00)
    static let surface      = Color.white.opacity(0.08)
    static let surfaceBorder = Color.white.opacity(0.13)
    static let textPrimary  = Color.white.opacity(0.92)
    static let textSecondary = Color.white.opacity(0.50)

    struct Background: View {
        var body: some View {
            ZStack {
                AppTheme.backgroundGradient.ignoresSafeArea()

                GeometryReader { geo in
                    Circle()
                        .fill(Color.purple.opacity(0.22))
                        .frame(width: 320, height: 320)
                        .blur(radius: 80)
                        .offset(x: -60, y: -40)

                    Circle()
                        .fill(Color.indigo.opacity(0.28))
                        .frame(width: 260, height: 260)
                        .blur(radius: 70)
                        .offset(x: geo.size.width - 160, y: geo.size.height - 300)
                }
                .ignoresSafeArea()
            }
        }
    }

    struct Card<Content: View>: View {
        let content: Content
        init(@ViewBuilder content: () -> Content) { self.content = content() }

        var body: some View {
            content
                .padding()
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(AppTheme.surfaceBorder, lineWidth: 1))
        }
    }

    static func checkmark(tint: Color = AppTheme.accentLight) -> some View {
        Image(systemName: "checkmark")
            .foregroundStyle(tint)
            .fontWeight(.semibold)
    }
}

extension View {
    func appBackground() -> some View {
        ZStack {
            AppTheme.Background()
            self
        }
    }

    func darkNavigationBar() -> some View {
        self.toolbarColorScheme(.dark, for: .navigationBar)
    }
}
