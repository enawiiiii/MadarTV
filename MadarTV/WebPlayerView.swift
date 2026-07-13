import SwiftUI
import WebKit

struct WebPlayerView: UIViewRepresentable {
    let url: URL
    let reloadToken: Int
    @Binding var statusMessage: String

    func makeCoordinator() -> Coordinator {
        Coordinator(statusMessage: $statusMessage)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.allowsAirPlayForMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.websiteDataStore = .default()

        let preferences = WKWebpagePreferences()
        preferences.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = preferences

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.bounces = false
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.025, green: 0.055, blue: 0.042, alpha: 1)
        webView.allowsBackForwardNavigationGestures = true

        context.coordinator.currentURL = url
        context.coordinator.lastReloadToken = reloadToken
        webView.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if context.coordinator.currentURL != url {
            context.coordinator.currentURL = url
            context.coordinator.lastReloadToken = reloadToken
            webView.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15))
        } else if context.coordinator.lastReloadToken != reloadToken {
            context.coordinator.lastReloadToken = reloadToken
            webView.reloadFromOrigin()
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var currentURL: URL?
        var lastReloadToken = 0
        private var statusMessage: Binding<String>

        init(statusMessage: Binding<String>) {
            self.statusMessage = statusMessage
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation?) {
            statusMessage.wrappedValue = "جارٍ الاتصال..."
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation?) {
            statusMessage.wrappedValue = ""
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation?, withError error: Error) {
            statusMessage.wrappedValue = "تعذر تحميل الصفحة"
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation?, withError error: Error) {
            statusMessage.wrappedValue = "الخادم غير متاح"
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            statusMessage.wrappedValue = "استعادة المشغل..."
            webView.reload()
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            if navigationAction.targetFrame == nil, let requestURL = navigationAction.request.url {
                webView.load(URLRequest(url: requestURL))
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}

