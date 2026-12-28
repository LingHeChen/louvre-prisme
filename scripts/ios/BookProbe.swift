// A simulator-only WebKit test runner for Prisme.html and Pocket.html.
import UIKit
import WebKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let win = UIWindow(windowScene: scene)
        win.rootViewController = BookProbe()
        win.makeKeyAndVisible()
        window = win
    }
}

final class BookProbe: UIViewController, WKNavigationDelegate {
    private var web: WKWebView!
    private let output = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    private func write(_ file: String, _ text: String) {
        try? text.write(to: output.appendingPathComponent(file), atomically:true, encoding:.utf8)
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        web = WKWebView(frame: view.bounds)
        web.navigationDelegate = self
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(web)
        guard let url = Bundle.main.url(forResource: "Prisme", withExtension:"html") else {
            write("error.txt", "Missing reference")
            return
        }
        web.loadFileURL(url, allowingReadAccessTo: url)
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        write("error.txt", String(describing:error))
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        write("error.txt", "WebContent terminated")
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Task { @MainActor in
            do {
                let js = try String(contentsOf:Bundle.main.url(forResource:"probe",withExtension:"js")!,
                                    encoding:.utf8)
                let pocket = ProcessInfo.processInfo.arguments.contains("pocket")
                if !pocket {
                    // Focus the search synchronously from the host after the worker
                    // is ready. A delayed, scripted click can lose activation on iOS.
                    var expanded = false
                    for _ in 0..<400 {
                        if !expanded {
                            let opened = try await web.evaluateJavaScript("(() => { const button = document.querySelector('[data-control=\"book.expand\"]'); button?.click(); return !!button; })()")
                            expanded = opened as? Bool == true
                        }
                        let ready = try await web.evaluateJavaScript("document.querySelectorAll('article').length === 60 && !!document.querySelector('[data-control=\"query.search-frame\"]')")
                        if ready as? Bool == true { break }
                        try await Task.sleep(nanoseconds:50_000_000)
                    }
                    web.becomeFirstResponder()
                    _ = try await web.evaluateJavaScript("document.querySelector('[data-control=\"query.search-frame\"]').click()")
                }
                // Windowed iPadOS can reject forced orientation updates. Exercise a
                // narrow host column on iPad, and a real scene rotation on iPhone.
                let pad = self.traitCollection.userInterfaceIdiom == .pad
                for phase in ["portrait", pad ? "column" : "landscape", "restored"] {
                    if pad {
                        let size = self.view.bounds
                        let width = phase == "column" ? min(390, size.width) : size.width
                        self.web.frame = CGRect(x: 0, y: 0, width: width, height: size.height)
                        self.view.backgroundColor = .secondarySystemBackground
                        try await Task.sleep(nanoseconds: 500_000_000)
                    } else if phase != "portrait", let scene = self.view.window?.windowScene {
                        let mask:UIInterfaceOrientationMask = phase == "landscape" ? .landscapeRight : .portrait
                        scene.requestGeometryUpdate(.iOS(interfaceOrientations:mask)) { error in
                            self.write("error.txt", "Rotation: " + error.localizedDescription)
                        }
                        try await Task.sleep(nanoseconds: 1_000_000_000)
                    }
                    let result = try await web.callAsyncJavaScript(js,arguments:["phase":phase, "standalone":pocket],
                                                                   in:nil,contentWorld:.page)
                    let metrics:String = (result as? String) ?? "Missing JavaScript result"
                    if !metrics.hasPrefix("{") { throw ProbeError.failed(metrics) }
                    let inset=view.safeAreaInsets
                    write(phase+".txt", metrics+"\nsafe=\(inset) bounds=\(view.bounds.size)")
                    // simctl may take several seconds to capture an early frame.
                    let ack=output.appendingPathComponent(phase+".ack")
                    for _ in 0..<400 {
                        if FileManager.default.fileExists(atPath:ack.path) { break }
                        try await Task.sleep(nanoseconds:100_000_000)
                    }
                    if !FileManager.default.fileExists(atPath:ack.path) {
                        throw ProbeError.failed("Screenshot was not acknowledged")
                    }
                }
                write("done.txt","OK")
            } catch {
                write("error.txt", String(describing:error)+" "+String(describing:(error as NSError).userInfo))
            }
        }
    }
    enum ProbeError: Error { case failed(String) }
}
