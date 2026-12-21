import SwiftUI
import UIKit
import WebKit

struct VerifySheet: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    let address: SavedAddress

    @State private var isLoading = true
    @State private var loadErrorMessage: String?
    @State private var reloadToken = UUID()
    @State private var copiedQuery = false

    private var lookupQuery: String {
        address.lavalLookupQuery
    }

    private var targetURL: URL {
        guard var components = URLComponents(url: AppConstants.lavalAddressSearchURL, resolvingAgainstBaseURL: false) else {
            return AppConstants.lavalAddressSearchURL
        }
        if !lookupQuery.isEmpty {
            components.queryItems = [URLQueryItem(name: "q", value: lookupQuery)]
        }
        return components.url ?? AppConstants.lavalAddressSearchURL
    }

    var body: some View {
        let theme = appState.activeTheme

        NavigationStack {
            VStack(spacing: 0) {
                queryHeaderBar(theme: theme)

                Divider()

                ZStack {
                    LavalLookupWebView(
                        url: targetURL,
                        prefillQuery: lookupQuery,
                        reloadToken: reloadToken,
                        isLoading: $isLoading,
                        loadErrorMessage: $loadErrorMessage
                    )

                    if let loadErrorMessage {
                        webErrorOverlay(message: loadErrorMessage, theme: theme)
                    } else if isLoading {
                        VStack(spacing: 10) {
                            ProgressView()
                            Text("Loading laval.ca...")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(16)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Divider()

                confirmationBar(theme: theme)
            }
            .navigationTitle("Verify on laval.ca")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            reloadToken = UUID()
                        } label: {
                            Label("Reload Page", systemImage: "arrow.clockwise")
                        }
                        Button {
                            openURL(targetURL)
                        } label: {
                            Label("Open in Safari", systemImage: "safari")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityLabel("More verification options")
                }
            }
        }
    }

    @ViewBuilder
    private func queryHeaderBar(theme: AppTheme) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("LOOKUP QUERY (STREET + SECTOR)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.secondary)
                    Text(lookupQuery.isEmpty ? address.displayAddress : lookupQuery)
                        .font(.caption.weight(.medium))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Button {
                    UIPasteboard.general.string = lookupQuery.isEmpty ? address.displayAddress : lookupQuery
                    copiedQuery = true
                    appState.statusToast = "Copied normalized lookup query."
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        copiedQuery = false
                    }
                } label: {
                    Label(copiedQuery ? "Copied" : "Copy", systemImage: copiedQuery ? "checkmark" : "doc.on.doc")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(theme.accentColor.opacity(0.14), in: Capsule())
                        .foregroundStyle(theme.accentColor)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 6) {
                Image(systemName: "info.circle")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text("Search laval.ca above, then confirm your zone below.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground))
    }

    @ViewBuilder
    private func webErrorOverlay(message: String, theme: AppTheme) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.exclamationmark")
                .font(.largeTitle)
                .foregroundStyle(.orange)
            Text("Could not load laval.ca")
                .font(.headline)
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            HStack(spacing: 12) {
                Button("Retry") {
                    loadErrorMessage = nil
                    reloadToken = UUID()
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.accentColor)

                Button("Open in Safari") {
                    openURL(targetURL)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }

    @ViewBuilder
    private func confirmationBar(theme: AppTheme) -> some View {
        VStack(spacing: 8) {
            Button {
                appState.confirmActiveAddress(zone: address.zone)
                dismiss()
            } label: {
                Label("Confirmed for Zone \(address.zone)", systemImage: "checkmark.shield.fill")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(theme.accentColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)

            HStack {
                Text("Updates last verified date & clears banner.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Open in Safari") {
                    openURL(targetURL)
                }
                .font(.caption2.weight(.semibold))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground))
    }
}

private struct LavalLookupWebView: UIViewRepresentable {
    let url: URL
    let prefillQuery: String
    let reloadToken: UUID
    @Binding var isLoading: Bool
    @Binding var loadErrorMessage: String?

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        context.coordinator.lastReloadToken = reloadToken
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.parent = self
        if context.coordinator.lastReloadToken != reloadToken {
            context.coordinator.lastReloadToken = reloadToken
            webView.load(URLRequest(url: url))
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var parent: LavalLookupWebView
        var lastReloadToken: UUID?

        init(parent: LavalLookupWebView) {
            self.parent = parent
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.parent.isLoading = true
                self.parent.loadErrorMessage = nil
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.parent.isLoading = false
                self.parent.loadErrorMessage = nil
            }
            injectPrefillQueryIfNeeded(into: webView)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handleError(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handleError(error)
        }

        private func handleError(_ error: Error) {
            let nsError = error as NSError
            if nsError.code == NSURLErrorCancelled { return }
            DispatchQueue.main.async {
                self.parent.isLoading = false
                self.parent.loadErrorMessage = error.localizedDescription
            }
        }

        private func injectPrefillQueryIfNeeded(into webView: WKWebView) {
            let query = parent.prefillQuery.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !query.isEmpty,
                  let jsonData = try? JSONSerialization.data(withJSONObject: [query]),
                  let jsonArray = String(data: jsonData, encoding: .utf8) else {
                return
            }

            let script = """
            (function() {
              try {
                var value = \(jsonArray)[0];
                var selectors = [
                  'input[type="search"]',
                  'input[name*="adresse" i]',
                  'input[placeholder*="adresse" i]',
                  'input[id*="adresse" i]',
                  'input[placeholder*="address" i]',
                  'input[name="q"]'
                ];
                for (var i = 0; i < selectors.length; i++) {
                  var el = document.querySelector(selectors[i]);
                  if (el && !el.value) {
                    var setter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value').set;
                    setter.call(el, value);
                    el.dispatchEvent(new Event('input', { bubbles: true }));
                    el.dispatchEvent(new Event('change', { bubbles: true }));
                    break;
                  }
                }
              } catch (e) {}
            })();
            """
            webView.evaluateJavaScript(script, completionHandler: nil)
        }
    }
}
