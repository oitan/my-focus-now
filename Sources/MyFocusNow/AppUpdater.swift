import AppKit
import CryptoKit
import Darwin
import Foundation

@MainActor
final class AppUpdater: ObservableObject {
    @Published private(set) var isChecking = false

    private let defaults = UserDefaults.standard
    private let lastCheckKey = "lastAutomaticUpdateCheck"
    private let skippedVersionKey = "skippedUpdateVersion"
    private let checkInterval: TimeInterval = 24 * 60 * 60
    private let installer = UpdateInstaller()

    func runDailyChecks() async {
        while !Task.isCancelled {
            let lastCheck = defaults.object(forKey: lastCheckKey) as? Date ?? .distantPast
            let delay = lastCheck.addingTimeInterval(checkInterval).timeIntervalSinceNow
            if delay > 0 {
                do { try await Task.sleep(for: .seconds(delay)) }
                catch { return }
                continue
            }
            if isChecking {
                do { try await Task.sleep(for: .seconds(60)) }
                catch { return }
                continue
            }

            defaults.set(Date(), forKey: lastCheckKey)
            await check(automatic: true)
        }
    }

    func check(automatic: Bool = false) async {
        guard !isChecking else { return }
        isChecking = true
        defer { isChecking = false }

        var installing = false
        do {
            let app = Bundle.main
            guard let installedVersion = app.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
                  let identifier = app.bundleIdentifier else {
                throw UpdateError("Open My Focus Now from its installed app bundle to check for updates.")
            }
            let release = try await UpdateRelease.latest()
            guard release.isNewer(than: installedVersion) else {
                if !automatic { showMessage("You’re up to date", "You’re running My Focus Now \(installedVersion).") }
                return
            }
            if automatic && defaults.string(forKey: skippedVersionKey) == release.tagName { return }

            let alert = NSAlert()
            alert.messageText = "My Focus Now \(release.version) is available"
            alert.informativeText = "You’re running version \(installedVersion)."
            alert.accessoryView = releaseNotesView(release.body)
            alert.addButton(withTitle: "Update Now")
            alert.addButton(withTitle: "Later").keyEquivalent = "\u{1b}"
            alert.addButton(withTitle: "Skip This Version")
            NSApp.activate(ignoringOtherApps: true)
            switch alert.runModal() {
            case .alertFirstButtonReturn:
                installing = true
                try await install(release, at: app.bundleURL, identifier: identifier)
            case .alertThirdButtonReturn:
                defaults.set(release.tagName, forKey: skippedVersionKey)
            default:
                break
            }
        } catch {
            if !automatic || installing {
                showMessage(installing ? "Couldn’t install the update" : "Couldn’t check for updates",
                            error.localizedDescription)
            }
        }
    }

    private func install(_ release: UpdateRelease, at app: URL, identifier: String) async throws {
        let stagedApp = try await installer.stage(release, alongside: app, identifier: identifier)
        let stagingFolder = stagedApp.deletingLastPathComponent()
        var keepBackup = false
        defer {
            if !keepBackup { try? FileManager.default.removeItem(at: stagingFolder) }
        }
        try UpdateInstaller.swap(app, stagedApp)
        do {
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.createsNewApplicationInstance = true
            let running = try await NSWorkspace.shared.openApplication(at: app, configuration: configuration)
            guard !running.isTerminated else { throw UpdateError("The updated app closed during launch.") }
        } catch {
            do {
                try UpdateInstaller.swap(app, stagedApp)
            } catch {
                keepBackup = true
                throw UpdateError("Couldn’t restore the previous app. A copy is available at \(stagedApp.path).")
            }
            throw error
        }
        try? FileManager.default.removeItem(at: stagingFolder)
        NSApp.terminate(nil)
    }

    private func showMessage(_ title: String, _ message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    private func releaseNotesView(_ notes: String?) -> NSScrollView {
        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 360, height: 160))
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder

        let text = NSTextView(frame: NSRect(origin: .zero, size: scroll.contentSize))
        text.isEditable = false
        text.isVerticallyResizable = true
        text.autoresizingMask = .width
        text.textContainerInset = NSSize(width: 8, height: 8)
        text.font = .systemFont(ofSize: NSFont.systemFontSize)
        let changelog = notes?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        text.string = changelog.isEmpty ? "No release notes were provided." : changelog
        scroll.documentView = text
        return scroll
    }
}

struct UpdateRelease: Decodable {
    struct Asset: Decodable {
        let name: String
        let digest: String?
    }

    private static let repository = "oitan/my-focus-now"

    let tagName: String
    let body: String?
    let assets: [Asset]

    var version: String { String(tagName.dropFirst()) }

    static func latest() async throws -> Self {
        let url = URL(string: "https://api.github.com/repos/\(repository)/releases/latest")!
        let (data, response) = try await URLSession.shared.data(from: url)
        try validate(response)
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let release = try decoder.decode(Self.self, from: data)
        guard release.tagName.hasPrefix("v"), versionParts(release.version) != nil else {
            throw UpdateError("GitHub returned an invalid release version.")
        }
        return release
    }

    func isNewer(than installedVersion: String) -> Bool {
        guard let installed = Self.versionParts(installedVersion),
              let available = Self.versionParts(version) else { return false }
        return installed.lexicographicallyPrecedes(available)
    }

    func installerAsset() throws -> (url: URL, digest: String) {
        let filename = "MyFocusNow.dmg"
        guard tagName.hasPrefix("v"), Self.versionParts(version) != nil,
              let digest = assets.first(where: { $0.name == filename })?.digest,
              digest.hasPrefix("sha256:"), digest.count == 71,
              let url = URL(string: "https://github.com/\(Self.repository)/releases/download/\(tagName)/\(filename)") else {
            throw UpdateError("This release is missing a verifiable installer.")
        }
        return (url, digest)
    }

    static func validate(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw UpdateError("GitHub couldn’t provide the update. Try again later.")
        }
    }

    private static func versionParts(_ version: String) -> [Int]? {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false)
        let numbers = parts.compactMap { part -> Int? in
            guard part.utf8.allSatisfy({ (48...57).contains($0) }) else { return nil }
            return Int(part)
        }
        return parts.count == 3 && numbers.count == 3 ? numbers : nil
    }
}

private actor UpdateInstaller {
    func stage(_ release: UpdateRelease, alongside app: URL, identifier: String) async throws -> URL {
        let files = FileManager.default
        let asset = try release.installerAsset()
        let (image, response) = try await URLSession.shared.download(from: asset.url)
        defer { try? files.removeItem(at: image) }
        try UpdateRelease.validate(response)
        let hash = SHA256.hash(data: try Data(contentsOf: image, options: .mappedIfSafe))
        let digest = "sha256:" + hash.map { String(format: "%02x", $0) }.joined()
        guard digest == asset.digest else { throw UpdateError("The download failed its checksum check.") }

        let mount = files.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try files.createDirectory(at: mount, withIntermediateDirectories: false)
        defer { _ = rmdir(mount.path) }
        try run("/usr/bin/hdiutil", ["attach", "-readonly", "-nobrowse", "-mountpoint", mount.path, image.path],
                failure: "Couldn’t open the downloaded disk image.")
        defer { try? run("/usr/bin/hdiutil", ["detach", mount.path], failure: "Couldn’t eject the disk image.") }

        let source = mount.appendingPathComponent("My Focus Now.app", isDirectory: true)
        guard let bundle = Bundle(url: source), bundle.bundleIdentifier == identifier,
              bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String == release.version else {
            throw UpdateError("The downloaded app doesn’t match this release.")
        }
        let folder = app.deletingLastPathComponent()
            .appendingPathComponent(".my-focus-now-update-\(UUID().uuidString)", isDirectory: true)
        try files.createDirectory(at: folder, withIntermediateDirectories: false)
        let stagedApp = folder.appendingPathComponent(app.lastPathComponent, isDirectory: true)
        do {
            try files.copyItem(at: source, to: stagedApp)
            try run("/usr/bin/codesign", ["--verify", "--strict", stagedApp.path],
                    failure: "The downloaded app failed its signature check.")
            return stagedApp
        } catch {
            try? files.removeItem(at: folder)
            throw error
        }
    }

    static func swap(_ app: URL, _ stagedApp: URL) throws {
        guard renameatx_np(AT_FDCWD, app.path, AT_FDCWD, stagedApp.path, UInt32(RENAME_SWAP)) == 0 else {
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
        }
    }

    private func run(_ executable: String, _ arguments: [String], failure: String) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw UpdateError(failure) }
    }
}

private struct UpdateError: LocalizedError {
    let errorDescription: String?

    init(_ message: String) { errorDescription = message }
}
