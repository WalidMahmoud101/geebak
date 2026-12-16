import AVFoundation
import Speech
import SwiftUI

@MainActor final class VoiceRecorder: ObservableObject {
    @Published var text = ""
    @Published var recording = false
    @Published var problem = false
    let engine = AVAudioEngine()
    private var task: SFSpeechRecognitionTask?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var recognizer: SFSpeechRecognizer?
    private var tap = false
    private var sessionID = UUID()
    func start() async {
        problem = false
        let authorized = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in continuation.resume(returning: status == .authorized) }
        }
        guard authorized, await AVAudioApplication.requestRecordPermission(), !Task.isCancelled,
            let rec = SFSpeechRecognizer(locale: Locale(identifier: arabic ? "ar-EG" : "en-US")), rec.isAvailable
        else {
            problem = true
            return
        }
        do {
            recognizer = rec
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement)
            try session.setActive(true)
            let req = SFSpeechAudioBufferRecognitionRequest()
            req.shouldReportPartialResults = true
            if rec.supportsOnDeviceRecognition { req.requiresOnDeviceRecognition = true }
            request = req
            let node = engine.inputNode
            let format = node.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else {
                problem = true
                stop()
                return
            }
            node.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in req.append(buffer) }
            tap = true
            engine.prepare()
            try engine.start()
            recording = true
            let token = sessionID
            task = rec.recognitionTask(with: req) { [weak self] result, error in
                Task { @MainActor in
                    guard let self, self.sessionID == token else { return }
                    if let result { self.text = result.bestTranscription.formattedString }
                    if error != nil || result?.isFinal == true {
                        self.problem = self.text.isEmpty
                        self.stop()
                    }
                }
            }
        } catch {
            problem = true
            stop()
        }
    }
    func stop() {
        sessionID = UUID()
        if engine.isRunning { engine.stop() }
        if tap {
            engine.inputNode.removeTap(onBus: 0)
            tap = false
        }
        request?.endAudio()
        task?.cancel()
        task = nil
        request = nil
        if recording || recognizer != nil {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        recognizer = nil
        recording = false
    }
}
struct VoiceView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let company: Bool
    @StateObject var voice = VoiceRecorder()
    @State var editor: Entry?
    @State var start = true
    @State var saved = false
    var candidates: [Entry] {
        let db = store.db
        return voice.text.components(separatedBy: .newlines).map(spokenDigits).joined(separator: "\n")
            .replacingOccurrences(
                of: #"\s+(?:and |و)(?=صرفت|دفعت|اشتريت|استلمت|قبضت|paid|spent|received|\d)"#, with: "\n",
                options: [.regularExpression, .caseInsensitive]
            )
            .components(separatedBy: CharacterSet(charactersIn: "\n؛;،")).enumerated().compactMap { index, line in
                guard let match = line.groups(#"\d+(?:[.,]\d+)*"#).first?.first, let amount = decimal(match), amount > 0
                else { return nil }
                let p = Capture(line)
                guard !p.request && !p.blocked && p.balance == nil else { return nil }
                let dir =
                    line.key.matches(
                        "اتبعتلي|جالي|جاتلي|رجعلي|اضف|ضيفلي|المرتب|اتحول لي|اتضافلي|حولي|حط في|paid me|reimbursed")
                    ? Direction.income : (p.direction ?? .expense)
                var e = db.draft(dir, company: dir == .expense && (company || line.key.matches("الشركه|company")))
                e.id += index
                e.amount = p.amount ?? amount
                e.merchant = line.replacingOccurrences(of: match, with: "").clean
                if let a = db.visibleAccounts.first(where: { line.key.contains($0.name.key) }) {
                    e.accountId = a.id
                    e.currency = a.currency
                }
                if p.amount != nil && e.currency != p.currency {
                    e.currency = p.currency
                    e.accountId = nil
                }
                db.classify(&e)
                if line.key.matches("امبارح|امس|yesterday") { e.timestamp = Date.now.offset(-1, .day).ms }
                if line.key.matches("للبيت|للمنزل|for home") { e.purpose = "HOME" }
                if line.key.matches("للعربيه|for the car") { e.purpose = "CAR" }
                if line.key.matches("للشغل|for work") { e.purpose = "WORK" }
                return e
            }
    }
    var body: some View {
        NavigationStack {
            Form {
                Button {
                    if voice.recording {
                        voice.stop()
                        if store.db.prefs.voiceAuto && !candidates.isEmpty { saveVoice(candidates) }
                    } else {
                        start.toggle()
                    }
                } label: {
                    Label(
                        voice.recording ? L("إيقاف التسجيل", "Stop recording") : L("سجّل تاني", "Record again"),
                        systemImage: voice.recording ? "stop.circle.fill" : "mic.fill"
                    ).font(.headline)
                }
                if voice.problem {
                    Text(
                        L(
                            "الصوت مش متاح. راجع الصلاحيات أو اكتب العملية.",
                            "Voice unavailable. Check permissions or type instead.")
                    ).font(.footnote)
                }
                TextField(L("صرفت ٢٠٠ جنيه بنزين", "Spent 200 EGP on fuel"), text: $voice.text, axis: .vertical)
                Text(
                    L(
                        "راجع كل عملية قبل الحفظ. تقدر تكتب أكتر من عملية، كل واحدة في سطر.",
                        "Review before saving. Enter one transaction per line.")
                ).font(.caption)
                Toggle(
                    L("حفظ عند الضغط على إيقاف", "Save when I tap Stop"),
                    isOn: Binding(
                        get: { store.db.prefs.voiceAuto }, set: { value in store.update { $0.prefs.voiceAuto = value } }
                    ))
                let list = candidates
                ForEach(list) { e in
                    Button {
                        voice.stop()
                        editor = e
                    } label: {
                        EntryRow(entry: e, account: store.db.account(e.accountId))
                    }.buttonStyle(.plain)
                }
                if !list.isEmpty {
                    Button(L("حفظ الكل", "Save all")) {
                        voice.stop()
                        saveVoice(list)
                    }.disabled(voice.recording)
                }
            }.navigationTitle(L("سجّل بصوتك", "Voice entry"))
                .toolbar { Button(L("إغلاق", "Close")) { dismiss() } }
                .task(id: start) { await voice.start() }
                .onDisappear { voice.stop() }
                .sheet(item: $editor, onDismiss: { dismiss() }) { EntryEditor(entry: $0, fresh: true) }
        }
    }
    func saveVoice(_ list: [Entry]) {
        guard !saved else { return }
        if store.update({ db in
            for var e in list {
                e.id = db.transactions.nextID
                db.save(e)
            }
        }) {
            saved = true
            dismiss()
        }
    }
}
