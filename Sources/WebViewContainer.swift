import SwiftUI
import WebKit
import UIKit

struct WebViewContainer: UIViewRepresentable {
    let url: URL
    @Binding var isLoaded: Bool
    @Binding var loadError: String?
    @Binding var reloadTrigger: UUID
    let onExternalURL: (URL) -> Void

    private static let safariUserAgent =
        "Mozilla/5.0 (iPhone; CPU iPhone OS 17_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Mobile/15E148 Safari/604.1"

    private static let darkBackground = UIColor(
        red: 11.0 / 255.0,
        green: 13.0 / 255.0,
        blue: 18.0 / 255.0,
        alpha: 1.0
    )

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.defaultWebpagePreferences.allowsContentJavaScript = true

        let injectionJS = """
        (function() {
            var metaContent = 'width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no, viewport-fit=cover';
            var meta = document.querySelector('meta[name="viewport"]');
            if (meta) {
                meta.setAttribute('content', metaContent);
            } else if (document.head) {
                meta = document.createElement('meta');
                meta.name = 'viewport';
                meta.content = metaContent;
                document.head.appendChild(meta);
            }

            if (!document.getElementById('ag-native-feel-style') && document.head) {
                var style = document.createElement('style');
                style.id = 'ag-native-feel-style';
                style.textContent = `
                    html, body {
                        -webkit-touch-callout: none;
                        overscroll-behavior: none;
                        -webkit-tap-highlight-color: transparent;
                    }
                    input, textarea, [contenteditable="true"], pre, code {
                        -webkit-user-select: text !important;
                        user-select: text !important;
                    }
                `;
                document.head.appendChild(style);
            }
        })();
        """
        let userScript = WKUserScript(
            source: injectionJS,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
        config.userContentController.addUserScript(userScript)

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.customUserAgent = Self.safariUserAgent
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = false
        webView.isOpaque = false
        webView.backgroundColor = Self.darkBackground
        webView.scrollView.backgroundColor = Self.darkBackground
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .automatic
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator

        context.coordinator.lastReloadTrigger = reloadTrigger
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.parent = self
        if context.coordinator.lastReloadTrigger != reloadTrigger {
            context.coordinator.lastReloadTrigger = reloadTrigger
            if webView.url != nil {
                webView.reload()
            } else {
                webView.load(URLRequest(url: url))
            }
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var parent: WebViewContainer
        var lastReloadTrigger: UUID = UUID()

        init(parent: WebViewContainer) {
            self.parent = parent
        }

        private func isInternalHost(_ host: String?) -> Bool {
            guard let host = host?.lowercased() else { return false }
            if host == "antigravity.google.com"
                || host == "accounts.google.com"
                || host == "accounts.youtube.com" {
                return true
            }
            return host.hasSuffix(".google.com")
                || host.hasSuffix(".gstatic.com")
                || host.hasSuffix(".googleusercontent.com")
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.parent.loadError = nil
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.parent.loadError = nil
                self.parent.isLoaded = true
            }
        }

        func webView(
            _ webView: WKWebView,
            didFail navigation: WKNavigation!,
            withError error: Error
        ) {
            handleError(error)
        }

        func webView(
            _ webView: WKWebView,
            didFailProvisionalNavigation navigation: WKNavigation!,
            withError error: Error
        ) {
            handleError(error)
        }

        private func handleError(_ error: Error) {
            let nsError = error as NSError
            if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
                return
            }
            DispatchQueue.main.async {
                self.parent.loadError = error.localizedDescription
            }
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let targetURL = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }

            let scheme = targetURL.scheme?.lowercased() ?? ""
            if scheme != "http" && scheme != "https" {
                if UIApplication.shared.canOpenURL(targetURL) {
                    UIApplication.shared.open(targetURL)
                }
                decisionHandler(.cancel)
                return
            }

            if navigationAction.navigationType == .linkActivated,
               !isInternalHost(targetURL.host) {
                DispatchQueue.main.async {
                    self.parent.onExternalURL(targetURL)
                }
                decisionHandler(.cancel)
                return
            }

            decisionHandler(.allow)
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            guard let targetURL = navigationAction.request.url else { return nil }
            if isInternalHost(targetURL.host) {
                webView.load(URLRequest(url: targetURL))
            } else {
                DispatchQueue.main.async {
                    self.parent.onExternalURL(targetURL)
                }
            }
            return nil
        }

        // MARK: - Native JS Dialogs

        private func topViewController() -> UIViewController? {
            guard let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }),
                  var top = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
            else { return nil }
            while let presented = top.presentedViewController {
                top = presented
            }
            return top
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptAlertPanelWithMessage message: String,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping () -> Void
        ) {
            guard let vc = topViewController() else {
                completionHandler()
                return
            }
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                completionHandler()
            })
            vc.present(alert, animated: true)
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptConfirmPanelWithMessage message: String,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping (Bool) -> Void
        ) {
            guard let vc = topViewController() else {
                completionHandler(false)
                return
            }
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Huỷ", style: .cancel) { _ in
                completionHandler(false)
            })
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                completionHandler(true)
            })
            vc.present(alert, animated: true)
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptTextInputPanelWithPrompt prompt: String,
            defaultText: String?,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping (String?) -> Void
        ) {
            guard let vc = topViewController() else {
                completionHandler(nil)
                return
            }
            let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
            alert.addTextField { textField in
                textField.text = defaultText
            }
            alert.addAction(UIAlertAction(title: "Huỷ", style: .cancel) { _ in
                completionHandler(nil)
            })
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                completionHandler(alert.textFields?.first?.text)
            })
            vc.present(alert, animated: true)
        }
    }
}
