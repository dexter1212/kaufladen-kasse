import SwiftUI
import AVFoundation

// MARK: - Hilfsklassen für die Audio-Threads

/// Zustand der einfachen Rauschsperre (Noise Gate); nur im Audio-Thread benutzt.
private final class GateState {
    var gain: Float = 0
    var holdUntil: TimeInterval = 0
    var lastPublish: TimeInterval = 0
}

// MARK: - Durchsage

/// "Durchsage" wie im Supermarkt: Taste halten, sprechen, Stimme kommt
/// verfremdet (Telefon-/Lautsprecher-Klang mit Hall) aus dem iPad.
///
/// Zwei Modi (für Erwachsene, umschaltbar):
/// - live: Mikrofon wird sofort verfremdet über den Lautsprecher abgespielt.
///   Gegen Rückkopplung ("Pfeifen") ist die Sprachverarbeitung des iPads
///   (Echounterdrückung) eingeschaltet, dazu eine Rauschsperre und eine
///   moderate Lautstärke.
/// - afterwards: Aufnahme beim Halten, Wiedergabe (verfremdet) nach dem Loslassen.
///   Hier kann es keine Rückkopplung geben.
final class PAAnnouncer: ObservableObject {
    enum Mode: String {
        case live
        case afterwards
    }

    /// Taste wird gerade gehalten.
    @Published private(set) var isActive = false
    /// Gong ist vorbei und das Mikrofon ist wirklich an.
    @Published private(set) var isOnAir = false
    /// Aktuelle Lautstärke des Mikrofons (0...1) für die Anzeige.
    @Published private(set) var level: CGFloat = 0
    /// Kurz true, wenn das Mikrofon nicht erlaubt ist.
    @Published private(set) var showDenied = false
    @Published var mode: Mode {
        didSet {
            UserDefaults.standard.set(mode.rawValue, forKey: "durchsageModus")
        }
    }

    // Nur Hauptthread
    private var generation = 0
    private var activeMode: Mode = .live
    private var activeChime = true
    private var watchdog: DispatchWorkItem?
    private var deniedWork: DispatchWorkItem?

    // Nur audioQueue
    private let audioQueue = DispatchQueue(label: "de.dennis.kaufladenkasse.durchsage")
    private var liveEngine: AVAudioEngine?
    private var liveTapNode: AVAudioNode?
    private var playbackEngine: AVAudioEngine?
    private var playbackPlayer: AVAudioPlayerNode?
    private var chimePlayer: AVAudioPlayer?
    private var pendingGen = -1
    private var sessionToken = 0

    /// Länge des Eröffnungs-Gongs (siehe openingChime).
    private let openingChimeLength: TimeInterval = 1.5
    /// Wie lange der Gong ungefähr dauert, bevor das Mikrofon aufgeht (Live-Modus).
    private let chimeDelay: TimeInterval = 0.95
    /// Im Modus "danach abspielen" startet die Aufnahme erst, wenn der Gong
    /// sicher zu Ende ist (Länge + kleiner Abstand).
    private var recordStartDelay: TimeInterval { return openingChimeLength + 0.3 }
    /// Maximale Dauer einer Durchsage.
    private let maxSeconds: TimeInterval = 30
    /// Ab dieser Lautstärke gilt Sprache (Rauschsperre).
    private let gateThreshold: Float = 0.010
    /// Kürzere Aufnahmen (versehentliches Antippen) werden nicht abgespielt.
    private let minRecordedSeconds: Double = 0.3

    /// Ist ein externes Mikrofon (Klinke, Lightning/USB) als Eingang gewählt?
    @Published private(set) var externalMic = false
    /// Kleine Diagnosezeile für Erwachsene (z. B. "⏪ 2.4s aufgenommen").
    @Published private(set) var debugText = ""
    private var routeObserver: NSObjectProtocol?
    private var configObserver: NSObjectProtocol?
    /// Aufnahme im Modus "danach abspielen" (nur audioQueue).
    private var recordFile: AVAudioFile?
    private var recordURL: URL?
    private var recordedFrames: AVAudioFramePosition = 0
    private var recordRate: Double = 44100
    private var recordPeak: Float = 0
    /// Läuft gerade eine Aufnahme im Modus "danach abspielen"?
    private var recordingActive = false

    init() {
        let saved = UserDefaults.standard.string(forKey: "durchsageModus") ?? ""
        mode = Mode(rawValue: saved) ?? .live
        routeObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.refreshMicInfo()
        }
        refreshMicInfo()
    }

    deinit {
        if let observer = routeObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    /// Prüft, ob ein externes Mikrofon angeschlossen ist (nur Anzeige).
    private func refreshMicInfo() {
        let inputs = AVAudioSession.sharedInstance().availableInputs ?? []
        externalMic = inputs.contains { PAAnnouncer.isExternalMic($0) }
    }

    /// Diagnosezeile setzen (von beliebigem Thread).
    private func setDebug(_ text: String) {
        DispatchQueue.main.async { [weak self] in
            self?.debugText = text
        }
    }

    static func isExternalMic(_ port: AVAudioSessionPortDescription) -> Bool {
        switch port.portType {
        case .headsetMic, .usbAudio, .lineIn:
            return true
        default:
            return false
        }
    }

    // MARK: Bedienung (Hauptthread)

    /// Taste gedrückt.
    func begin(chime: Bool) {
        guard !isActive else { return }
        let session = AVAudioSession.sharedInstance()
        switch session.recordPermission {
        case .granted:
            startAnnouncement(chime: chime)
        case .undetermined:
            // Beim ersten Mal erscheint die Abfrage, danach noch einmal drücken.
            session.requestRecordPermission { [weak self] granted in
                DispatchQueue.main.async {
                    if !granted {
                        self?.flashDenied()
                    }
                }
            }
        default:
            flashDenied()
        }
    }

    /// Taste losgelassen (oder Abbruch).
    func end() {
        guard isActive else { return }
        isActive = false
        isOnAir = false
        level = 0
        watchdog?.cancel()
        watchdog = nil
        let mode = activeMode
        let chime = activeChime
        audioQueue.async { [weak self] in
            self?.audioStop(mode: mode, chime: chime)
        }
    }

    private func startAnnouncement(chime: Bool) {
        isActive = true
        isOnAir = false
        generation += 1
        let gen = generation
        let mode = self.mode
        activeMode = mode
        activeChime = chime

        watchdog?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.end()
        }
        watchdog = work
        DispatchQueue.main.asyncAfter(deadline: .now() + maxSeconds, execute: work)

        audioQueue.async { [weak self] in
            self?.audioStart(gen: gen, mode: mode, chime: chime)
        }
    }

    private func cancelStart(gen: Int) {
        guard generation == gen, isActive else { return }
        isActive = false
        isOnAir = false
        level = 0
        watchdog?.cancel()
        watchdog = nil
    }

    private func flashDenied() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
            showDenied = true
        }
        deniedWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            withAnimation(.easeOut(duration: 0.3)) {
                self?.showDenied = false
            }
        }
        deniedWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6, execute: work)
    }

    // MARK: Audio (audioQueue)

    /// Externes Mikrofon (Klinke, Lightning/USB) als Eingang bevorzugen, die
    /// Ausgabe aber über den iPad-Lautsprecher laufen lassen. Ist ein
    /// Bluetooth-Lautsprecher (A2DP) verbunden, bleibt die Ausgabe dort.
    private func configureRoute(_ session: AVAudioSession) {
        let inputs = session.availableInputs ?? []
        if let external = inputs.first(where: { PAAnnouncer.isExternalMic($0) }) {
            try? session.setPreferredInput(external)
        } else {
            try? session.setPreferredInput(nil)
        }
        let bluetoothOutput = session.currentRoute.outputs.contains { output in
            output.portType == .bluetoothA2DP || output.portType == .bluetoothLE || output.portType == .bluetoothHFP
        }
        if bluetoothOutput {
            try? session.overrideOutputAudioPort(.none)
        } else {
            try? session.overrideOutputAudioPort(.speaker)
        }
    }

    private func audioStart(gen: Int, mode: Mode, chime: Bool) {
        teardownPlayback()
        teardownLive()
        sessionToken += 1
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothA2DP])
            try session.setActive(true)
            configureRoute(session)
        } catch {
            DispatchQueue.main.async { [weak self] in
                self?.cancelStart(gen: gen)
            }
            return
        }
        pendingGen = gen
        var delay: TimeInterval = 0.05
        if chime {
            playChime(PAAnnouncer.openingChime)
            // Im Modus "danach abspielen" darf der Gong nicht mit aufgenommen werden.
            delay = (mode == .afterwards) ? recordStartDelay : chimeDelay
        }
        audioQueue.asyncAfter(deadline: .now() + delay) { [weak self] in
            self?.goLive(gen: gen, mode: mode)
        }
    }

    private func goLive(gen: Int, mode: Mode) {
        // Wurde die Taste inzwischen losgelassen, passiert nichts.
        guard pendingGen == gen else { return }
        do {
            try buildAndStartEngine(mode: mode)
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                if self.generation == gen && self.isActive {
                    self.isOnAir = true
                }
            }
        } catch {
            teardownLive()
            DispatchQueue.main.async { [weak self] in
                self?.cancelStart(gen: gen)
            }
        }
    }

    private func buildAndStartEngine(mode: Mode) throws {
        let engine = AVAudioEngine()
        let input = engine.inputNode

        // Live nur mit Sprachverarbeitung (Echounterdrückung). Klappt das nicht,
        // wird automatisch "aufnehmen und danach abspielen" benutzt.
        var live = (mode == .live)
        if live {
            do {
                try input.setVoiceProcessingEnabled(true)
            } catch {
                live = false
            }
        }

        let hardwareFormat = input.outputFormat(forBus: 0)
        let rate = hardwareFormat.sampleRate
        guard rate > 0,
              let mono = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1) else {
            throw NSError(domain: "Durchsage", code: 1)
        }

        var tapFormat: AVAudioFormat = mono
        let tapNode: AVAudioNode
        // Nur im Live-Modus vorhanden (Rauschsperre).
        var gateNode: AVAudioMixerNode? = nil
        if live {
            let inMixer = AVAudioMixerNode()
            let gate = AVAudioMixerNode()
            gate.outputVolume = 0
            engine.attach(inMixer)
            engine.attach(gate)
            engine.connect(input, to: inMixer, format: nil)
            engine.connect(inMixer, to: gate, format: mono)
            gateNode = gate

            let chain = attachEffects(to: engine, format: mono)
            engine.connect(gate, to: chain.head, format: mono)
            engine.connect(chain.tail, to: engine.mainMixerNode, format: mono)
            tapNode = inMixer
            tapFormat = mono
        } else {
            // Nur aufnehmen: Der Eingang läuft in einen Mixer, dessen
            // Lautstärke fest auf 0 steht, damit nichts hörbar wird.
            // Aufgenommen wird direkt am Eingang (vor diesem Mixer).
            let mute = AVAudioMixerNode()
            mute.outputVolume = 0
            engine.attach(mute)
            engine.connect(input, to: mute, format: nil)
            // Damit die Engine den Eingang überhaupt verarbeitet, muss der
            // Mixer mit dem Ausgang verbunden sein. Lautstärke 0 = unhörbar.
            engine.connect(mute, to: engine.mainMixerNode, format: nil)
            mute.outputVolume = 0
            tapNode = input
            tapFormat = hardwareFormat
        }

        // Aufnahme in eine Datei (nur Modus "danach abspielen").
        var file: AVAudioFile? = nil
        if !live {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("durchsage-aufnahme.caf")
            try? FileManager.default.removeItem(at: url)
            do {
                file = try AVAudioFile(forWriting: url, settings: tapFormat.settings,
                                       commonFormat: tapFormat.commonFormat, interleaved: tapFormat.isInterleaved)
                recordURL = url
            } catch {
                setDebug("⏪ Aufnahmedatei: \(error.localizedDescription)")
            }
            recordFile = file
            recordedFrames = 0
            recordPeak = 0
            recordRate = tapFormat.sampleRate
            recordingActive = true
        }
        let maxFrames = AVAudioFramePosition(tapFormat.sampleRate * maxSeconds)
        let state = GateState()
        let threshold = gateThreshold
        let isLive = live

        tapNode.installTap(onBus: 0, bufferSize: 1024, format: tapFormat) { [weak self] buffer, _ in
            guard let channel = buffer.floatChannelData?[0] else { return }
            let count = Int(buffer.frameLength)
            if count == 0 { return }
            var sum: Float = 0
            for i in 0..<count {
                let v = channel[i]
                sum += v * v
            }
            let rms = (sum / Float(count)).squareRoot()
            if let file = file, file.length < maxFrames {
                do {
                    try file.write(from: buffer)
                } catch {
                    // Einzelne Schreibfehler ignorieren.
                }
            }

            let now = ProcessInfo.processInfo.systemUptime
            if isLive, let gate = gateNode {
                // Rauschsperre: nur durchlassen, solange gesprochen wird.
                if rms > threshold {
                    state.holdUntil = now + 0.3
                }
                let target: Float = now < state.holdUntil ? 1 : 0
                state.gain += (target - state.gain) * 0.4
                gate.outputVolume = state.gain
            }
            if now - state.lastPublish > 0.05 {
                state.lastPublish = now
                let shown = CGFloat(min(1, rms * 10))
                DispatchQueue.main.async {
                    self?.level = shown
                }
            }
        }

        engine.prepare()
        try engine.start()
        liveEngine = engine
        liveTapNode = tapNode
    }

    /// Klang einer Lautsprecher-Durchsage: Telefon-Bandbreite, leichte
    /// Verzerrung, Hall.
    private func attachEffects(to engine: AVAudioEngine, format: AVAudioFormat) -> (head: AVAudioNode, tail: AVAudioNode) {
        let eq = AVAudioUnitEQ(numberOfBands: 3)
        let highPass = eq.bands[0]
        highPass.filterType = .highPass
        highPass.frequency = 400
        highPass.bypass = false
        let lowPass = eq.bands[1]
        lowPass.filterType = .lowPass
        lowPass.frequency = 3500
        lowPass.bypass = false
        let presence = eq.bands[2]
        presence.filterType = .parametric
        presence.frequency = 1800
        presence.bandwidth = 1.0
        presence.gain = 6
        presence.bypass = false
        eq.globalGain = 0

        let distortion = AVAudioUnitDistortion()
        distortion.loadFactoryPreset(.speechRadioTower)
        distortion.wetDryMix = 30

        let reverb = AVAudioUnitReverb()
        reverb.loadFactoryPreset(.largeHall)
        reverb.wetDryMix = 28

        // Vorsichtige Gesamtlautstärke gegen Rückkopplung.
        let output = AVAudioMixerNode()
        output.outputVolume = 0.75

        engine.attach(eq)
        engine.attach(distortion)
        engine.attach(reverb)
        engine.attach(output)
        engine.connect(eq, to: distortion, format: format)
        engine.connect(distortion, to: reverb, format: format)
        engine.connect(reverb, to: output, format: format)
        return (head: eq, tail: output)
    }

    private func audioStop(mode: Mode, chime: Bool) {
        pendingGen = -1
        let wasRecording = recordingActive && liveEngine != nil
        recordingActive = false
        let wasLive = (liveEngine != nil && !wasRecording)
        // Tap entfernen und Engine stoppen, dann ist die Datei fertig geschrieben.
        teardownLive()
        recordFile = nil

        var frames: AVAudioFramePosition = 0
        var peak: Float = 0
        if wasRecording, let url = recordURL, let file = try? AVAudioFile(forReading: url) {
            frames = file.length
            peak = PAAnnouncer.peak(of: file)
        }
        let seconds = recordRate > 0 ? Double(frames) / recordRate : 0

        if wasRecording {
            setDebug(String(format: "⏪ %.1fs aufgenommen, Pegel %.2f", seconds, peak))
        }

        if wasRecording, seconds >= minRecordedSeconds, let url = recordURL {
            startPlayback(url: url, seconds: seconds, recordedPeak: peak)
        } else {
            if wasRecording {
                setDebug(String(format: "⏪ nur %.1fs aufgenommen – nichts abgespielt", seconds))
            }
            if wasLive && chime {
                playChime(PAAnnouncer.closingChime)
                scheduleDeactivate(after: 1.2)
            } else {
                // Der Eröffnungs-Gong läuft evtl. noch.
                scheduleDeactivate(after: 1.5)
            }
        }
    }

    private func startPlayback(url: URL, seconds: Double, recordedPeak: Float) {
        // Zuerst die Aufnahme-Engine ist schon gestoppt. Jetzt auf reine
        // Wiedergabe umstellen (Mikrofon aus) und ERST DANACH eine neue
        // Engine erzeugen. Ein Kategoriewechsel stoppt eine bestehende Engine.
        let session = AVAudioSession.sharedInstance()
        try? session.setActive(false)
        do {
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
        } catch {
            setDebug("⏪ Wiedergabe-Sitzung: \(error.localizedDescription)")
        }
        let bluetoothOutput = session.currentRoute.outputs.contains { output in
            output.portType == .bluetoothA2DP || output.portType == .bluetoothLE || output.portType == .bluetoothHFP
        }
        try? session.overrideOutputAudioPort(bluetoothOutput ? .none : .speaker)

        do {
            let file = try AVAudioFile(forReading: url)
            let format = file.processingFormat

            let engine = AVAudioEngine()
            let player = AVAudioPlayerNode()
            engine.attach(player)
            let chain = attachEffects(to: engine, format: format)
            engine.connect(player, to: chain.head, format: format)
            engine.connect(chain.tail, to: engine.mainMixerNode, format: format)

            // Leise Aufnahmen etwas anheben (höchstens 4-fach).
            player.volume = recordedPeak > 0.0005 ? min(max(1, 0.6 / recordedPeak), 4) : 1

            engine.prepare()
            try engine.start()
            playbackEngine = engine
            playbackPlayer = player
            sessionToken += 1
            let token = sessionToken

            // Konfigurationswechsel (z. B. Route) stoppt die Engine: neu starten.
            if let old = configObserver {
                NotificationCenter.default.removeObserver(old)
            }
            configObserver = NotificationCenter.default.addObserver(
                forName: .AVAudioEngineConfigurationChange,
                object: engine,
                queue: nil
            ) { [weak self] _ in
                self?.audioQueue.async {
                    guard let self = self, let engine = self.playbackEngine, !engine.isRunning else { return }
                    try? engine.start()
                    self.playbackPlayer?.play()
                }
            }

            player.scheduleFile(file, at: nil, completionCallbackType: .dataPlayedBack) { [weak self] _ in
                self?.audioQueue.async {
                    guard let self = self, self.sessionToken == token else { return }
                    self.setDebug(String(format: "⏪ %.1fs aufgenommen, Pegel %.2f – abgespielt", seconds, recordedPeak))
                    self.scheduleDeactivate(after: 0.3)
                }
            }
            player.play()
            setDebug(String(format: "⏪ %.1fs aufgenommen, Pegel %.2f – Wiedergabe läuft", seconds, recordedPeak))
            // Sicherheitsnetz, falls die Rückmeldung ausbleibt.
            scheduleDeactivate(after: seconds + 4.0)
        } catch {
            setDebug("⏪ Wiedergabe-Fehler: \(error.localizedDescription)")
            scheduleDeactivate(after: 0.3)
        }
    }

    /// Größter Betrag eines Samples in der Datei (für Diagnose und Lautstärke).
    static func peak(of file: AVAudioFile) -> Float {
        let format = file.processingFormat
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 8192) else { return 0 }
        var peak: Float = 0
        file.framePosition = 0
        while file.framePosition < file.length {
            do {
                try file.read(into: buffer)
            } catch {
                break
            }
            let count = Int(buffer.frameLength)
            if count == 0 { break }
            guard let channels = buffer.floatChannelData else { break }
            for c in 0..<Int(format.channelCount) {
                for i in 0..<count {
                    peak = max(peak, abs(channels[c][i]))
                }
            }
        }
        file.framePosition = 0
        return peak
    }

    private func teardownLive() {
        if let engine = liveEngine {
            liveTapNode?.removeTap(onBus: 0)
            engine.stop()
        }
        liveEngine = nil
        liveTapNode = nil
    }

    private func teardownPlayback() {
        playbackPlayer?.stop()
        playbackEngine?.stop()
        playbackPlayer = nil
        playbackEngine = nil
    }

    /// Gibt die Audio-Sitzung wieder frei, wenn nicht inzwischen etwas Neues läuft.
    private func scheduleDeactivate(after seconds: TimeInterval) {
        let token = sessionToken
        audioQueue.asyncAfter(deadline: .now() + seconds) { [weak self] in
            guard let self = self, self.sessionToken == token, self.pendingGen == -1 else { return }
            self.teardownPlayback()
            let session = AVAudioSession.sharedInstance()
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            try? session.setCategory(.ambient)
        }
    }

    // MARK: Gong

    private func playChime(_ data: Data) {
        do {
            let player = try AVAudioPlayer(data: data)
            player.volume = 0.9
            player.prepareToPlay()
            player.play()
            chimePlayer = player
        } catch {
            // Kein Gong ist nicht schlimm.
        }
    }

    /// Dreiklang "Ding-Dong-Dang" wie im Supermarkt.
    static let openingChime: Data = PAAnnouncer.makeChime(notes: [(784.0, 0.0), (659.3, 0.30), (523.3, 0.60)], length: 1.5)
    /// Kurzer Zweiklang zum Abschluss.
    static let closingChime: Data = PAAnnouncer.makeChime(notes: [(659.3, 0.0), (523.3, 0.25)], length: 0.9)

    /// Erzeugt einen Gong als WAV-Daten (16 Bit, mono) aus Sinustönen.
    static func makeChime(notes: [(Double, Double)], length: Double) -> Data {
        let rate = 22050
        let count = Int(length * Double(rate))
        var samples = [Int16](repeating: 0, count: count)
        let twoPi = 2.0 * Double.pi
        for i in 0..<count {
            let t = Double(i) / Double(rate)
            var value = 0.0
            for note in notes {
                let freq = note.0
                let start = note.1
                if t < start { continue }
                let tt = t - start
                let attack = min(1.0, tt / 0.004)
                let envelope = exp(-tt * 4.0) * attack
                let base = sin(twoPi * freq * tt)
                let second = 0.35 * sin(twoPi * 2.0 * freq * tt)
                let third = 0.12 * sin(twoPi * 3.0 * freq * tt)
                value += envelope * (base + second + third)
            }
            let clipped = max(-1.0, min(1.0, value * 0.35))
            samples[i] = Int16(clipped * 32000.0)
        }

        var data = Data()
        let dataBytes = UInt32(count * 2)
        func put32(_ number: UInt32) {
            var x = number.littleEndian
            withUnsafeBytes(of: &x) { data.append(contentsOf: $0) }
        }
        func put16(_ number: UInt16) {
            var x = number.littleEndian
            withUnsafeBytes(of: &x) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: Array("RIFF".utf8))
        put32(36 + dataBytes)
        data.append(contentsOf: Array("WAVE".utf8))
        data.append(contentsOf: Array("fmt ".utf8))
        put32(16)
        put16(1)               // PCM
        put16(1)               // mono
        put32(UInt32(rate))
        put32(UInt32(rate * 2))
        put16(2)
        put16(16)
        data.append(contentsOf: Array("data".utf8))
        put32(dataBytes)
        for sample in samples {
            put16(UInt16(bitPattern: sample))
        }
        return data
    }
}

// MARK: - Oberfläche

/// Große Taste "Durchsage": Halten = sprechen.
struct AnnounceButton: View {
    @ObservedObject var announcer: PAAnnouncer
    let chimes: Bool

    @GestureState private var pressing = false

    var body: some View {
        ZStack {
            if announcer.isActive {
                // Nur während der Durchsage vorhanden. Wird die Durchsage
                // beendet, verschwindet die Ansicht samt Animation komplett,
                // deshalb kann das Pulsieren nicht "hängen bleiben".
                PulseRing(announcer: announcer)
            }
            ZStack {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: announcer.isOnAir ? [Color.toyRed, Color.toyPink] : [Color.toyPink, Color.toyPurple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Text("📢")
                    .font(.system(size: 54))
            }
            .frame(width: 92, height: 92)
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .strokeBorder(Color.white, lineWidth: 4)
            )
            .shadow(color: announcer.isActive ? Color.toyRed.opacity(0.9) : Color.black.opacity(0.2),
                    radius: announcer.isActive ? 18 : 4, x: 0, y: 3)
        }
        .frame(width: 92, height: 92)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .updating($pressing) { _, state, _ in
                    state = true
                }
        )
        .onChange(of: pressing) { _, isPressing in
            if isPressing {
                announcer.begin(chime: chimes)
            } else {
                announcer.end()
            }
        }
        .accessibilityLabel("Durchsage")
        .accessibilityAddTraits(.isButton)
    }
}

/// Pulsierender Ring mit Pegelanzeige. Die Größe wird aus der Uhrzeit
/// berechnet (TimelineView), es gibt also keine gespeicherte Animation,
/// die nach dem Ende weiterlaufen könnte.
struct PulseRing: View {
    @ObservedObject var announcer: PAAnnouncer

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let wave = 0.5 + 0.5 * sin(t * 2.0 * Double.pi / 1.0)
            ZStack {
                Circle()
                    .strokeBorder(Color.white.opacity(0.9), lineWidth: 6)
                    .frame(width: 92, height: 92)
                    .scaleEffect(1.08 + announcer.level * 0.35)
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .strokeBorder(Color.toyRed.opacity(0.25 + 0.5 * wave), lineWidth: 8)
                    .frame(width: 104, height: 104)
                    .scaleEffect(1.0 + 0.06 * wave)
            }
        }
        .allowsHitTesting(false)
    }
}
/// Kleiner Schalter für Erwachsene: live sprechen oder aufnehmen und danach abspielen.
struct AnnounceModeToggle: View {
    @ObservedObject var announcer: PAAnnouncer

    var body: some View {
        Button {
            announcer.mode = (announcer.mode == .live) ? .afterwards : .live
        } label: {
            Text(announcer.mode == .live ? "🎙 Live" : "🎙 ⏪")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(.gray)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.white.opacity(0.8)))
        }
        .accessibilityLabel(announcer.mode == .live ? "Durchsage live" : "Durchsage nach dem Loslassen")
    }
}

/// Zeigt kurz 🎤🚫, wenn das Mikrofon nicht erlaubt ist.
struct MicDeniedOverlay: View {
    @ObservedObject var announcer: PAAnnouncer

    var body: some View {
        ZStack {
            if announcer.showDenied {
                ZStack {
                    Circle()
                        .fill(Color.toyYellow)
                    Circle()
                        .strokeBorder(Color.white, lineWidth: 8)
                    Text("🎤")
                        .font(.system(size: 130))
                    Text("🚫")
                        .font(.system(size: 110))
                        .offset(x: 50, y: 40)
                }
                .frame(width: 260, height: 260)
                .shadow(color: Color.black.opacity(0.25), radius: 10, x: 0, y: 6)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .allowsHitTesting(false)
    }
}
