/// Runs a validated invocation against a device provider.
public struct Runner {
    private let provider: any AudioDeviceProviding
    private let log: (String) -> Void

    /// - Parameter log: receives `--verbose` messages.
    public init(provider: any AudioDeviceProviding, log: @escaping (String) -> Void = { _ in }) {
        self.provider = provider
        self.log = log
    }

    /// Returns the text for stdout, or nil when there is nothing to print.
    public func run(_ invocation: Invocation) throws -> String? {
        let devices = try provider.outputDevices()
        log("found \(devices.count) output device(s)")

        if invocation.action == .list {
            if invocation.json { return Formatting.listJSON(devices) }
            return devices.isEmpty ? nil : Formatting.listText(devices)
        }

        let device = try DeviceSelection.resolve(invocation.target, in: devices)
        log("target: \(device.name) (uid \(device.uid), \(device.transport.rawValue), source \(device.source?.label ?? "-"))")

        if invocation.action == .status {
            return invocation.json ? Formatting.statusJSON(device) : Formatting.statusText(device)
        }

        if let condition = invocation.condition, !condition.isMet(by: device.source) {
            let message = "condition not met: \(condition.flag), but the active source is \(device.source?.label ?? "unknown")"
            if invocation.strict {
                throw MuteAudioError.conditionNotMet(message)
            }
            log("\(message); nothing changed")
            return invocation.json ? Formatting.actionJSON(invocation.action, performed: false, device: device) : nil
        }

        let muted = invocation.action == .mute
        try provider.setMute(muted, on: device)
        log("\(muted ? "muted" : "unmuted") \(device.name)")

        guard invocation.json else { return nil }
        let updated = try provider.outputDevices().first { $0.id == device.id } ?? device
        return Formatting.actionJSON(invocation.action, performed: true, device: updated)
    }
}
