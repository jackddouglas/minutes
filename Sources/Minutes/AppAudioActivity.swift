import AppKit
import CoreAudio

/// Group Core Audio process objects by their owning supported app before
/// looking at activity. The mic and the speakers can live in different helpers.
struct AppAudioActivity {
  var processes: [String: [AudioObjectID]] = [:]
  var streams: [String: CallStreams] = [:]

  @MainActor init(applications: [AudioSource]) throws {
    let scopes = applications.compactMap { app -> AppAudioScope? in
      guard let path = NSRunningApplication(processIdentifier: app.processID)?.bundleURL?.path else {
        return nil
      }
      return AppAudioScope(processID: app.processID, bundleID: app.bundleID, bundlePath: path)
    }
    for process in try AudioHardwareSystem.shared.processes {
      guard let pid = try? process.pid, pid != getpid() else { continue }
      let bundle = try? process.bundleID
      var path = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
      let length = proc_pidpath(pid, &path, UInt32(path.count))
      let executable = length > 0
        ? String(decoding: path.prefix { $0 != 0 }.map(UInt8.init(bitPattern:)), as: UTF8.self)
        : nil
      guard let scope = scopes.first(where: {
        $0.includes(pid: pid, bundle: bundle, executablePath: executable)
      }) else {
        continue
      }
      let id = scope.bundleID
      processes[id, default: []].append(process.id)
      guard let input = try? process.isRunningInput, let output = try? process.isRunningOutput
      else { continue }
      let previous = streams[id]
      streams[id] = CallStreams(
        input: input || previous?.input == true, output: output || previous?.output == true)
    }
  }

  func combinedStreams(for bundles: Set<String>) -> CallStreams? {
    let selected = bundles.compactMap { streams[$0] }
    guard !selected.isEmpty else { return nil }
    return CallStreams(input: selected.contains(where: \.input), output: selected.contains(where: \.output))
  }
}
