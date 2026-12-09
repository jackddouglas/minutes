import AppKit
import CoreAudio

/// An app can use the microphone from a helper process.
struct AppAudioActivity {
  var processes: [String: [AudioObjectID]] = [:]
  private var activeInputs: [String: Bool] = [:]
  private var unreadableInputs = Set<String>()

  // Shared WebKit XPC services run outside their browser bundle with launchd as parent.
  // The libSystem responsibility lookup is optional. Without it, leave the helper unscoped.
  private typealias ResponsiblePID = @convention(c) (pid_t) -> pid_t
  private static let responsiblePID: ResponsiblePID? = {
    guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2),
      "responsibility_get_pid_responsible_for_pid") else { return nil }
    return unsafeBitCast(symbol, to: ResponsiblePID.self)
  }()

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
      let owner = bundle == "com.apple.WebKit.GPU" ? Self.responsiblePID?(pid) : nil
      var path = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
      let length = proc_pidpath(pid, &path, UInt32(path.count))
      let executable = length > 0
        ? String(decoding: path.prefix { $0 != 0 }.map(UInt8.init(bitPattern:)), as: UTF8.self)
        : nil
      guard let scope = scopes.first(where: {
        $0.includes(pid: pid, bundle: bundle, executablePath: executable, webKitOwner: owner)
      }) else {
        continue
      }
      let id = scope.bundleID
      processes[id, default: []].append(process.id)
      guard let input = try? process.isRunningInput else { unreadableInputs.insert(id); continue }
      activeInputs[id] = input || activeInputs[id] == true
    }
  }

  func inputActive(for bundleID: String) -> Bool? {
    unreadableInputs.contains(bundleID) ? nil : activeInputs[bundleID]
  }
}
