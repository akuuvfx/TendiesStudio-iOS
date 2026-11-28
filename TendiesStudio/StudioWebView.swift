import SwiftUI
import WebKit
import UniformTypeIdentifiers
import PhotosUI
import UIKit

struct StudioWebView: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        let content = WKUserContentController()
        content.add(context.coordinator, name: "tendiesShare")
        configuration.userContentController = content

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 8/255, green: 10/255, blue: 14/255, alpha: 1)
        webView.scrollView.backgroundColor = webView.backgroundColor
        webView.loadFileURL(Bundle.main.url(forResource: "TendiesStudio", withExtension: "html")!, allowingReadAccessTo: Bundle.main.resourceURL!)
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler, UIDocumentPickerDelegate, PHPickerViewControllerDelegate {
        weak var webView: WKWebView?
        private var pendingCompletion: (([URL]?) -> Void)?
        private var pendingPicker: UIDocumentPickerViewController?
        private var temporaryExports: [URL] = []

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { self.webView = webView }

        @available(iOS 18.4, *)
        func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
            pendingCompletion = completionHandler
            let choose = UIAlertController(title: "Importer un fichier", message: "Choisissez une source", preferredStyle: .actionSheet)
            choose.addAction(UIAlertAction(title: "Fichiers", style: .default) { [weak self] _ in
                guard let self else { return }
                let types: [UTType] = [.item, .image, .movie, .data, .archive, .json]
                let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
                picker.delegate = self
                picker.allowsMultipleSelection = parameters.allowsMultipleSelection
                self.pendingPicker = picker
                self.present(picker)
            })
            choose.addAction(UIAlertAction(title: "Photothèque", style: .default) { [weak self] _ in
                guard let self else { return }
                var config = PHPickerConfiguration(photoLibrary: .shared())
                config.filter = .images
                config.selectionLimit = parameters.allowsMultipleSelection ? 0 : 1
                let picker = PHPickerViewController(configuration: config)
                picker.delegate = self
                self.present(picker)
            })
            choose.addAction(UIAlertAction(title: "Annuler", style: .cancel) { [weak self] _ in
                self?.pendingCompletion?(nil); self?.pendingCompletion = nil
            })
            if let popover = choose.popoverPresentationController { popover.sourceView = webView; popover.sourceRect = CGRect(x: webView.bounds.midX, y: webView.bounds.midY, width: 1, height: 1) }
            present(choose)
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            pendingCompletion?(urls); pendingCompletion = nil; pendingPicker = nil
        }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            pendingCompletion?(nil); pendingCompletion = nil; pendingPicker = nil
        }
        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard !results.isEmpty else { pendingCompletion?(nil); pendingCompletion = nil; return }
            let group = DispatchGroup()
            let lock = NSLock()
            var urls: [URL] = []
            for (index, result) in results.enumerated() {
                group.enter()
                result.itemProvider.loadFileRepresentation(forTypeIdentifier: UTType.image.identifier) { url, _ in
                    defer { group.leave() }
                    guard let url else { return }
                    let destination = FileManager.default.temporaryDirectory.appendingPathComponent("photo-\(index)-\(url.lastPathComponent)")
                    do { try? FileManager.default.removeItem(at: destination); try FileManager.default.copyItem(at: url, to: destination); lock.lock(); urls.append(destination); lock.unlock() } catch { print("Photo import failed: \(error)") }
                }
            }
            group.notify(queue: .main) { [weak self] in
                self?.pendingCompletion?(urls.isEmpty ? nil : urls); self?.pendingCompletion = nil
            }
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let data = message.body as? [String: String], let encoded = data["data"], let name = data["name"],
                  let comma = encoded.firstIndex(of: ","), let bytes = Data(base64Encoded: String(encoded[encoded.index(after: comma)...])) else { return }
            let safeName = URL(fileURLWithPath: name).lastPathComponent
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(safeName.isEmpty ? "export" : safeName)
            do {
                try bytes.write(to: url, options: .atomic)
                temporaryExports.append(url)
                let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                if let popover = sheet.popoverPresentationController { popover.sourceView = webView; popover.sourceRect = CGRect(x: webView?.bounds.midX ?? 0, y: webView?.bounds.midY ?? 0, width: 1, height: 1) }
                present(sheet)
            } catch { print("Export failed: \(error)") }
        }

        private func present(_ controller: UIViewController) {
            guard let root = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).flatMap({ $0.windows }).first(where: \.isKeyWindow)?.rootViewController else { return }
            var top = root
            while let next = top.presentedViewController { top = next }
            top.present(controller, animated: true)
        }
    }
}
