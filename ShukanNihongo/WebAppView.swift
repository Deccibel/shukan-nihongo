import SwiftUI
import WebKit
import AVFoundation
import UserNotifications

/// Affiche l'appli (web/index.html, embarquée dans l'app, fonctionne hors ligne)
/// et relie la page aux fonctions natives : sauvegarde, voix japonaise, rappels, nouveaux cours.
struct WebAppView: UIViewRepresentable {
    func makeCoordinator() -> Bridge { Bridge() }

    func makeUIView(context: Context) -> WKWebView {
        let bridge = context.coordinator
        let controller = WKUserContentController()
        for name in ["save", "speak", "status", "courseDone"] {
            controller.add(bridge, name: name)
        }
        let boot = "window.__NATIVE=true;window.__SAVED=\(bridge.savedJSON());window.__COURSES=\(bridge.cachedCoursesJSON());"
        controller.addUserScript(WKUserScript(source: boot, injectionTime: .atDocumentStart, forMainFrameOnly: true))

        let config = WKWebViewConfiguration()
        config.userContentController = controller
        config.allowsInlineMediaPlayback = true

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.bounces = false
        bridge.webView = webView

        if let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "web") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        bridge.start()
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

final class Bridge: NSObject, WKScriptMessageHandler {
    /// Les nouveaux cours écrits chaque semaine sont publiés ici.
    static let coursesURL = URL(string: "https://raw.githubusercontent.com/Deccibel/shukan-nihongo/main/courses.json")!

    weak var webView: WKWebView?
    private let synth = AVSpeechSynthesizer()

    private var docs: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    private var progressFile: URL { docs.appendingPathComponent("progress.json") }
    private var coursesFile: URL { docs.appendingPathComponent("courses.json") }

    // MARK: Démarrage

    func start() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        fetchCourses()
        NotificationCenter.default.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in
            self?.fetchCourses()
        }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    // MARK: Fichiers

    private func validJSON(_ s: String) -> String? {
        guard let d = s.data(using: .utf8), (try? JSONSerialization.jsonObject(with: d)) != nil else { return nil }
        return s
    }

    func savedJSON() -> String {
        (try? String(contentsOf: progressFile, encoding: .utf8)).flatMap(validJSON) ?? "null"
    }

    func cachedCoursesJSON() -> String {
        (try? String(contentsOf: coursesFile, encoding: .utf8)).flatMap(validJSON) ?? "null"
    }

    private func fetchCourses() {
        let request = URLRequest(url: Self.coursesURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        URLSession.shared.dataTask(with: request) { [weak self] data, response, _ in
            guard let self, let data,
                  (response as? HTTPURLResponse)?.statusCode == 200,
                  let text = String(data: data, encoding: .utf8),
                  self.validJSON(text) != nil else { return }
            try? data.write(to: self.coursesFile, options: .atomic)
            DispatchQueue.main.async {
                self.webView?.evaluateJavaScript("window.__setCourses && window.__setCourses(\(text))")
            }
        }.resume()
    }

    // MARK: Messages de la page

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        switch message.name {
        case "save":
            if let text = message.body as? String, validJSON(text) != nil {
                try? text.write(to: progressFile, atomically: true, encoding: .utf8)
            }
        case "speak":
            if let text = message.body as? String { speak(text) }
        case "status":
            var done = false
            if let text = message.body as? String, let data = text.data(using: .utf8),
               let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                done = obj["doneThisWeek"] as? Bool ?? false
            }
            scheduleReminders(doneThisWeek: done)
        case "courseDone":
            scheduleReminders(doneThisWeek: true)
        default:
            break
        }
    }

    // MARK: Voix japonaise

    private func speak(_ text: String) {
        synth.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "ja-JP")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.85
        synth.speak(utterance)
    }

    // MARK: Rappels du samedi

    /// Samedi 10h30 et dimanche 18h, sur les 8 prochaines semaines.
    /// La semaine en cours est sautée si le cours est déjà fait.
    private func scheduleReminders(doneThisWeek: Bool) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 2
        cal.timeZone = .current
        let now = Date()
        guard let weekStart = cal.dateInterval(of: .weekOfYear, for: now)?.start else { return }

        let saturday = [
            "土曜日だ！ C'est samedi : ton cours de japonais t'attend.",
            "頑張って！ 1 h de japonais aujourd'hui, et le numéro de la semaine est bouclé.",
            "今日は授業の日 : c'est jour de cours. Ton prochain numéro est prêt.",
            "よし、始めよう！ Un café, ton iPhone, et c'est parti pour le cours du samedi."
        ]
        let sunday = [
            "まだ間に合う : il est encore temps de faire le cours de la semaine.",
            "日曜日 : le numéro de la semaine t'attend toujours. Même un chapitre, c'est déjà ça.",
            "Pas eu le temps samedi ? Fais au moins l'échauffement ce soir. ファイト！"
        ]

        for week in 0..<8 {
            if week == 0 && doneThisWeek { continue }
            guard let start = cal.date(byAdding: .weekOfYear, value: week, to: weekStart) else { continue }
            let slots: [(Int, Int, Int, String)] = [
                (5, 10, 30, saturday[week % saturday.count]),
                (6, 18, 0, sunday[week % sunday.count])
            ]
            for (offset, hour, minute, body) in slots {
                guard let day = cal.date(byAdding: .day, value: offset, to: start),
                      let fire = cal.date(bySettingHour: hour, minute: minute, second: 0, of: day),
                      fire > now else { continue }
                let content = UNMutableNotificationContent()
                content.title = "週刊 Shūkan Nihongo"
                content.body = body
                content.sound = .default
                let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                center.add(UNNotificationRequest(identifier: "shukan-\(week)-\(offset)", content: content, trigger: trigger))
            }
        }
    }
}
