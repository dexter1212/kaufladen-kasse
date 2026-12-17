import SwiftUI
import UIKit
import AVFoundation

// MARK: - Hilfsklassen für die Audio-Threads

/// Zustand der einfachen Rauschsperre (Noise Gate); nur im Audio-Thread benutzt.
private final class GateState {
    var gain: Float = 0
    var holdUntil: TimeInterval = 0
    var lastPublish: TimeInterval = 0
}

// MARK: - Durchsage (Live)

/// "Durchsage" wie im Supermarkt: Taste halten, sprechen, Stimme kommt live
/// verfremdet (Telefon-/Lautsprecher-Klang mit Hall) aus dem iPad.
///
/// Gegen Rückkopplung ("Pfeifen") ist die Sprachverarbeitung des iPads
/// (Echounterdrückung) eingeschaltet, dazu eine Rauschsperre, eine moderate
/// Lautstärke und (beim eingebauten Mikrofon) nach Möglichkeit die obere
/// Mikrofonkapsel weg vom Home-Button.
final class PAAnnouncer: ObservableObject {
    /// Taste wird gerade gehalten.
    @Published private(set) var isActive = false
    /// Gong ist vorbei und das Mikrofon ist wirklich an.
    @Published private(set) var isOnAir = false
    /// Aktuelle Lautstärke des Mikrofons (0...1) für die Anzeige.
    @Published private(set) var level: CGFloat = 0
    /// Kurz true, wenn das Mikrofon nicht erlaubt ist.
    @Published private(set) var showDenied = false
    /// Ist ein externes Mikrofon (Klinke, Lightning/USB) als Eingang gewählt?
    @Published private(set) var externalMic = false

    // Nur Hauptthread
    private var generation = 0
    private var activeChime = true
    private var watchdog: DispatchWorkItem?
    private var deniedWork: DispatchWorkItem?

    // Nur audioQueue
    private let audioQueue = DispatchQueue(label: "de.dennis.kaufladenkasse.durchsage")
    private var liveEngine: AVAudioEngine?
    private var liveTapNode: AVAudioNode?
    private var chimePlayer: AVAudioPlayer?
    private var pendingGen = -1
    private var sessionToken = 0

    /// Wie lange der Gong ungefähr dauert, bevor das Mikrofon aufgeht.
    private let chimeDelay: TimeInterval = 0.95
    /// Maximale Dauer einer Durchsage.
    private let maxSeconds: TimeInterval = 30
    /// Ab dieser Lautstärke gilt Sprache (Rauschsperre).
    private let gateThreshold: Float = 0.010

    private var routeObserver: NSObjectProtocol?

    init() {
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

    /// Prüft, ob ein externes Mikrofon angeschlossen ist.
    private func refreshMicInfo() {
        let inputs = AVAudioSession.sharedInstance().availableInputs ?? []
        externalMic = inputs.contains { PAAnnouncer.isExternalMic($0) }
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
        let chime = activeChime
        audioQueue.async { [weak self] in
            self?.audioStop(chime: chime)
        }
    }

    private func startAnnouncement(chime: Bool) {
        isActive = true
        isOnAir = false
        generation += 1
        let gen = generation
        activeChime = chime

        watchdog?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.end()
        }
        watchdog = work
        DispatchQueue.main.asyncAfter(deadline: .now() + maxSeconds, execute: work)

        audioQueue.async { [weak self] in
            self?.audioStart(gen: gen, chime: chime)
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

    /// Externes Mikrofon (Klinke, Lightning/USB) bevorzugen; beim eingebauten
    /// Mikrofon nach Möglichkeit die obere Kapsel (.top, Fallback .front)
    /// wählen, weg vom Home-Button/Lautsprecher.
    ///
    /// Hinweis: Bei aktiviertem Voice Processing nutzt iOS intern teils mehrere
    /// Mikrofone zur Echounterdrückung und trifft die letzte Entscheidung selbst.
    private func configureRoute(_ session: AVAudioSession) {
        let inputs = session.availableInputs ?? []
        if let external = inputs.first(where: { PAAnnouncer.isExternalMic($0) }) {
            do {
                try session.setPreferredInput(external)
            } catch {
                print("Durchsage: Externes Mikrofon konnte nicht gesetzt werden: \(error)")
            }
        } else if let builtIn = inputs.first(where: { $0.portType == .builtInMic }) {
            do {
                try session.setPreferredInput(builtIn)
            } catch {
                print("Durchsage: Eingebautes Mikrofon konnte nicht gesetzt werden: \(error)")
            }
            if let dataSources = builtIn.dataSources, !dataSources.isEmpty {
                let preferredSource = dataSources.first(where: { $0.orientation == .top })
                    ?? dataSources.first(where: { $0.orientation == .front })
                if let source = preferredSource {
                    if let patterns = source.supportedPolarPatterns, patterns.contains(.cardioid) {
                        do {
                            try source.setPreferredPolarPattern(.cardioid)
                        } catch {
                            print("Durchsage: Richtcharakteristik konnte nicht gesetzt werden: \(error)")
                        }
                    }
                    do {
                        try builtIn.setPreferredDataSource(source)
                    } catch {
                        print("Durchsage: Mikrofon-Datenquelle konnte nicht gesetzt werden: \(error)")
                    }
                }
            }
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

    private func audioStart(gen: Int, chime: Bool) {
        teardownLive()
        sessionToken += 1
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothA2DP])
            try session.setActive(true)
            configureRoute(session)
        } catch {
            print("Durchsage: Audio-Sitzung fehlgeschlagen: \(error)")
            DispatchQueue.main.async { [weak self] in
                self?.cancelStart(gen: gen)
            }
            return
        }
        pendingGen = gen
        let delay: TimeInterval = chime ? chimeDelay : 0.05
        if chime {
            playChime(PAAnnouncer.openingChime)
        }
        audioQueue.asyncAfter(deadline: .now() + delay) { [weak self] in
            self?.goLive(gen: gen)
        }
    }

    private func goLive(gen: Int) {
        // Wurde die Taste inzwischen losgelassen, passiert nichts.
        guard pendingGen == gen else { return }
        do {
            try buildAndStartEngine()
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                if self.generation == gen && self.isActive {
                    self.isOnAir = true
                }
            }
        } catch {
            print("Durchsage: Engine-Start fehlgeschlagen: \(error)")
            teardownLive()
            DispatchQueue.main.async { [weak self] in
                self?.cancelStart(gen: gen)
            }
        }
    }

    private func buildAndStartEngine() throws {
        let engine = AVAudioEngine()
        let input = engine.inputNode

        // Sprachverarbeitung (Echounterdrückung) gegen Rückkopplung.
        do {
            try input.setVoiceProcessingEnabled(true)
        } catch {
            print("Durchsage: Voice Processing nicht verfügbar: \(error)")
        }

        let hardwareFormat = input.outputFormat(forBus: 0)
        let rate = hardwareFormat.sampleRate
        guard rate > 0,
              let mono = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1) else {
            throw NSError(domain: "Durchsage", code: 1)
        }

        let inMixer = AVAudioMixerNode()
        let gate = AVAudioMixerNode()
        gate.outputVolume = 0
        engine.attach(inMixer)
        engine.attach(gate)
        engine.connect(input, to: inMixer, format: nil)
        engine.connect(inMixer, to: gate, format: mono)

        let chain = attachEffects(to: engine, format: mono)
        engine.connect(gate, to: chain.head, format: mono)
        engine.connect(chain.tail, to: engine.mainMixerNode, format: mono)

        let state = GateState()
        let threshold = gateThreshold

        inMixer.installTap(onBus: 0, bufferSize: 1024, format: mono) { [weak self] buffer, _ in
            guard let channel = buffer.floatChannelData?[0] else { return }
            let count = Int(buffer.frameLength)
            if count == 0 { return }
            var sum: Float = 0
            for i in 0..<count {
                let v = channel[i]
                sum += v * v
            }
            let rms = (sum / Float(count)).squareRoot()

            let now = ProcessInfo.processInfo.systemUptime
            // Rauschsperre: nur durchlassen, solange gesprochen wird.
            if rms > threshold {
                state.holdUntil = now + 0.3
            }
            let target: Float = now < state.holdUntil ? 1 : 0
            state.gain += (target - state.gain) * 0.4
            gate.outputVolume = state.gain

            if now - state.lastPublish > 0.05 {
                state.lastPublish = now
                let shown = CGFloat(min(Float(1), rms * 10))
                DispatchQueue.main.async {
                    self?.level = shown
                }
            }
        }

        engine.prepare()
        try engine.start()
        liveEngine = engine
        liveTapNode = inMixer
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

    private func audioStop(chime: Bool) {
        pendingGen = -1
        let wasLive = (liveEngine != nil)
        teardownLive()

        if wasLive && chime {
            playChime(PAAnnouncer.closingChime)
            scheduleDeactivate(after: 1.2)
        } else {
            // Der Eröffnungs-Gong läuft evtl. noch.
            scheduleDeactivate(after: 1.5)
        }
    }

    private func teardownLive() {
        if let engine = liveEngine {
            liveTapNode?.removeTap(onBus: 0)
            engine.stop()
        }
        liveEngine = nil
        liveTapNode = nil
    }

    /// Gibt die Audio-Sitzung wieder frei, wenn nicht inzwischen etwas Neues läuft.
    private func scheduleDeactivate(after seconds: TimeInterval) {
        let token = sessionToken
        audioQueue.asyncAfter(deadline: .now() + seconds) { [weak self] in
            guard let self = self, self.sessionToken == token, self.pendingGen == -1 else { return }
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
            let t: Double = context.date.timeIntervalSinceReferenceDate
            let wave: Double = 0.5 + 0.5 * sin(t * 2.0 * Double.pi / 1.0)
            let levelScale: CGFloat = 1.08 + announcer.level * 0.35
            let ringScale: CGFloat = CGFloat(1.0 + 0.06 * wave)
            ZStack {
                Circle()
                    .strokeBorder(Color.white.opacity(0.9), lineWidth: 6)
                    .frame(width: 92, height: 92)
                    .scaleEffect(levelScale)
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .strokeBorder(Color.toyRed.opacity(0.25 + 0.5 * wave), lineWidth: 8)
                    .frame(width: 104, height: 104)
                    .scaleEffect(ringScale)
            }
        }
        .allowsHitTesting(false)
    }
}

/// Zeigt während der Durchsage mit einem großen, hüpfenden Pfeil und 🎤,
/// wo ins obere iPad-Mikrofon gesprochen werden soll (passt sich der
/// Drehung des iPads an).
struct SpeakArrowOverlay: View {
    @ObservedObject var announcer: PAAnnouncer

    private static func currentOrientation() -> UIInterfaceOrientation {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let active = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
        return active?.interfaceOrientation ?? .portrait
    }

    var body: some View {
        ZStack {
            if announcer.isActive {
                TimelineView(.animation) { context in
                    let orientation = SpeakArrowOverlay.currentOrientation()
                    let t: Double = context.date.timeIntervalSinceReferenceDate
                    let wave: Double = 0.5 + 0.5 * sin(t * 2.0 * Double.pi / 0.7)
                    let bounce: CGFloat = CGFloat(wave * 14.0)
                    let pulse: CGFloat = CGFloat(1.0 + 0.06 * wave)
                    arrowContainer(for: orientation, bounce: bounce, pulse: pulse)
                }
                .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func arrowContainer(for orientation: UIInterfaceOrientation, bounce: CGFloat, pulse: CGFloat) -> some View {
        switch orientation {
        case .portraitUpsideDown:
            // Home-Button oben → physische Oberkante unten mittig.
            VStack {
                Spacer()
                VStack(spacing: 6) {
                    micCircle
                    arrowCircle(degrees: 180.0)
                }
                .scaleEffect(pulse)
                .offset(x: 0, y: bounce)
                .padding(.bottom, 22)
            }
        case .landscapeLeft:
            // Home-Button links → physische Oberkante rechts mittig.
            HStack {
                Spacer()
                HStack(spacing: 6) {
                    micCircle
                    arrowCircle(degrees: 90.0)
                }
                .scaleEffect(pulse)
                .offset(x: bounce, y: 0)
                .padding(.trailing, 22)
            }
        case .landscapeRight:
            // Home-Button rechts → physische Oberkante links mittig.
            HStack {
                HStack(spacing: 6) {
                    arrowCircle(degrees: -90.0)
                    micCircle
                }
                .scaleEffect(pulse)
                .offset(x: -bounce, y: 0)
                .padding(.leading, 22)
                Spacer()
            }
        default:
            // Portrait (Standard): Home-Button unten → physische Oberkante oben mittig.
            VStack {
                VStack(spacing: 6) {
                    arrowCircle(degrees: 0.0)
                    micCircle
                }
                .scaleEffect(pulse)
                .offset(x: 0, y: -bounce)
                .padding(.top, 26)
                Spacer()
            }
        }
    }

    private func arrowCircle(degrees: Double) -> some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: announcer.isOnAir ? [Color.toyRed, Color.toyOrange] : [Color.toyOrange, Color.toyYellow],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Circle()
                .strokeBorder(Color.white, lineWidth: 5)
            Image(systemName: "arrow.up")
                .font(.system(size: 46, weight: .black))
                .foregroundStyle(.white)
                .rotationEffect(.degrees(degrees))
        }
        .frame(width: 86, height: 86)
        .shadow(color: Color.black.opacity(0.28), radius: 8, x: 0, y: 4)
    }

    private var micCircle: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.95))
            Circle()
                .strokeBorder(Color.toyRed.opacity(0.8), lineWidth: 4)
            Text("🎤")
                .font(.system(size: 38))
        }
        .frame(width: 64, height: 64)
        .shadow(color: Color.black.opacity(0.22), radius: 6, x: 0, y: 3)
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
