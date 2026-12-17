//
//  RecordingAudioRoute.swift
//
//
//  Created by Kai Enderes on 18.12.26.
//

@preconcurrency import AVFoundation
import UIKit

/// Output routing for voice message playback.
enum RecordingAudioRoutePolicy {
    /// Speaker when the phone is away from the ear, receiver when it is held to the ear.
    static func outputPort(nearEar: Bool) -> AVAudioSession.PortOverride {
        return nearEar ? .none : .speaker
    }
}

/// Configures the audio session and proximity monitoring for voice message playback.
@MainActor
final class RecordingAudioRouteController {
    static let shared = RecordingAudioRouteController()

    private let audioSession = AVAudioSession.sharedInstance()
    private var activeOwners: Set<UUID> = []
    private var proximityObserver: NSObjectProtocol?
    private var savedSession: (category: AVAudioSession.Category, mode: AVAudioSession.Mode, options: AVAudioSession.CategoryOptions)?

    private init() {}

    func begin(owner: UUID) {
        if activeOwners.isEmpty {
            savedSession = (audioSession.category, audioSession.mode, audioSession.categoryOptions)
            try? audioSession.setCategory(.playAndRecord, mode: .default, options: [.allowBluetooth])
            try? audioSession.setActive(true)
            startProximityMonitoring()
        }
        activeOwners.insert(owner)
        applyRoute()
    }

    func end(owner: UUID) {
        activeOwners.remove(owner)
        guard activeOwners.isEmpty else { return }
        stopProximityMonitoring()
        if let saved = savedSession {
            try? audioSession.setCategory(saved.category, mode: saved.mode, options: saved.options)
            try? audioSession.overrideOutputAudioPort(.none)
            savedSession = nil
        }
    }

    private func startProximityMonitoring() {
        guard proximityObserver == nil else { return }
        let device = UIDevice.current
        device.isProximityMonitoringEnabled = true
        proximityObserver = NotificationCenter.default.addObserver(
            forName: UIDevice.proximityStateDidChangeNotification,
            object: device,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.applyRoute()
            }
        }
    }

    private func stopProximityMonitoring() {
        if let observer = proximityObserver {
            NotificationCenter.default.removeObserver(observer)
            proximityObserver = nil
        }
        UIDevice.current.isProximityMonitoringEnabled = false
    }

    private func applyRoute() {
        guard !activeOwners.isEmpty else { return }
        try? audioSession.overrideOutputAudioPort(RecordingAudioRoutePolicy.outputPort(nearEar: UIDevice.current.proximityState))
    }
}
