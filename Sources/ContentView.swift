import SwiftUI
import SafariServices

private struct ExternalLink: Identifiable {
    let id = UUID()
    let url: URL
}

struct ContentView: View {
    private let targetURL = URL(string: "https://antigravity.google.com/")!
    private let bgColor = Color(red: 11.0 / 255.0, green: 13.0 / 255.0, blue: 18.0 / 255.0)

    @State private var isLoaded = false
    @State private var loadError: String?
    @State private var reloadTrigger = UUID()
    @State private var externalLink: ExternalLink?

    var body: some View {
        ZStack {
            bgColor.ignoresSafeArea()

            WebViewContainer(
                url: targetURL,
                isLoaded: $isLoaded,
                loadError: $loadError,
                reloadTrigger: $reloadTrigger,
                onExternalURL: { url in
                    externalLink = ExternalLink(url: url)
                }
            )
            .ignoresSafeArea(.container, edges: .bottom)

            if !isLoaded && loadError == nil {
                splashOverlay
                    .transition(.opacity)
            }

            if let errorMessage = loadError {
                errorOverlay(message: errorMessage)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: isLoaded)
        .sheet(item: $externalLink) { link in
            SafariSheet(url: link.url)
                .ignoresSafeArea()
        }
    }

    private var splashOverlay: some View {
        ZStack {
            bgColor.ignoresSafeArea()
            VStack(spacing: 18) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.15)
                Text("Antigravity")
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.92))
                    .tracking(0.4)
            }
        }
    }

    private func errorOverlay(message: String) -> some View {
        ZStack {
            bgColor.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 40, weight: .medium))
                    .foregroundColor(.white.opacity(0.75))

                Text("Không thể kết nối Antigravity")
                    .font(.headline)
                    .foregroundColor(.white)

                Text(message)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Button {
                    loadError = nil
                    reloadTrigger = UUID()
                } label: {
                    Text("Thử lại")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 26)
                        .padding(.vertical, 10)
                        .background(Color.white)
                        .clipShape(Capsule())
                }
                .padding(.top, 4)
            }
        }
    }
}

private struct SafariSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let vc = SFSafariViewController(url: url)
        vc.preferredBarTintColor = UIColor(
            red: 11.0 / 255.0,
            green: 13.0 / 255.0,
            blue: 18.0 / 255.0,
            alpha: 1.0
        )
        vc.preferredControlTintColor = .white
        return vc
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
