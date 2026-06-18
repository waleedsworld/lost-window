import AppKit
import ApplicationServices
import Foundation

let lostWindowVersion = "1.1.0"

enum LostWindowError: LocalizedError {
  case accessibilityPermissionMissing
  case missingCommand
  case missingAppName
  case noRegularApps
  case frontmostAppUnavailable
  case appNotFound(String)
  case noRecoverableWindow(String)

  var errorDescription: String? {
    switch self {
    case .accessibilityPermissionMissing:
      return "Accessibility access is missing. Enable it for the app running this command in System Settings > Privacy & Security > Accessibility."
    case .missingCommand:
      return "Missing command. Use list, frontmost, or fix."
    case .missingAppName:
      return "Missing app name. Use: fix \"App Name\""
    case .noRegularApps:
      return "No regular running apps found."
    case .frontmostAppUnavailable:
      return "Could not determine the frontmost app."
    case .appNotFound(let name):
      return "Could not find a regular running app named '\(name)'."
    case .noRecoverableWindow(let name):
      return "Couldn't find a recoverable window for \(name). The app may not have a standard window right now."
    }
  }
}

func fail(_ error: Error) -> Never {
  let message = (error as? LocalizedError)?.errorDescription ?? String(describing: error)
  FileHandle.standardError.write(Data((message + "\n").utf8))
  exit(1)
}

func regularApps() -> [NSRunningApplication] {
  let sortedApps = NSWorkspace.shared.runningApplications
    .filter { app in
      app.activationPolicy == .regular &&
      !app.isTerminated &&
      (app.localizedName?.isEmpty == false)
    }
    .sorted {
      ($0.localizedName ?? "").localizedCaseInsensitiveCompare($1.localizedName ?? "") == .orderedAscending
    }

  var seen = Set<String>()
  var uniqueApps: [NSRunningApplication] = []

  for app in sortedApps {
    let key = (app.bundleIdentifier?.lowercased())
      ?? (app.localizedName ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

    if seen.insert(key).inserted {
      uniqueApps.append(app)
    }
  }

  return uniqueApps
}

func frontmostRegularApp() -> NSRunningApplication? {
  guard let app = NSWorkspace.shared.frontmostApplication, app.activationPolicy == .regular else {
    return nil
  }
  return app
}

func app(named input: String) -> NSRunningApplication? {
  let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
  guard !trimmed.isEmpty else { return nil }

  let apps = regularApps()

  if let exact = apps.first(where: { ($0.localizedName ?? "").caseInsensitiveCompare(trimmed) == .orderedSame }) {
    return exact
  }

  return apps.first(where: { ($0.localizedName ?? "").localizedCaseInsensitiveContains(trimmed) })
}

func pause(_ seconds: TimeInterval) {
  RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds))
}

func copyAttribute<T>(_ element: AXUIElement, attribute: String) -> T? {
  var value: CFTypeRef?
  let error = AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
  guard error == .success else { return nil }
  return value as? T
}

// AXPosition / AXSize come back as AXValue boxes, not plain CFTypes, so they
// need AXValueGetValue to unwrap rather than a straight `as?` cast. Fetch the
// raw box first, then let the concrete helpers below decode it.
func copyAXValueBox(_ element: AXUIElement, attribute: String) -> AXValue? {
  var value: CFTypeRef?
  guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success,
        let raw = value,
        CFGetTypeID(raw) == AXValueGetTypeID() else { return nil }
  return (raw as! AXValue)
}

func copyPoint(_ element: AXUIElement, attribute: String) -> CGPoint? {
  guard let box = copyAXValueBox(element, attribute: attribute) else { return nil }
  var point = CGPoint.zero
  guard AXValueGetValue(box, .cgPoint, &point) else { return nil }
  return point
}

func copySize(_ element: AXUIElement, attribute: String) -> CGSize? {
  guard let box = copyAXValueBox(element, attribute: attribute) else { return nil }
  var size = CGSize.zero
  guard AXValueGetValue(box, .cgSize, &size) else { return nil }
  return size
}

func setBool(_ element: AXUIElement, attribute: String, value: Bool) {
  let ref: CFBoolean = value ? kCFBooleanTrue : kCFBooleanFalse
  _ = AXUIElementSetAttributeValue(element, attribute as CFString, ref)
}

func setPoint(_ element: AXUIElement, attribute: String, point: CGPoint) {
  var mutablePoint = point
  guard let value = AXValueCreate(.cgPoint, &mutablePoint) else { return }
  _ = AXUIElementSetAttributeValue(element, attribute as CFString, value)
}

func perform(_ element: AXUIElement, action: String) {
  _ = AXUIElementPerformAction(element, action as CFString)
}

func appReference(for app: NSRunningApplication) -> String {
  if let bundleIdentifier = app.bundleIdentifier, !bundleIdentifier.isEmpty {
    return "id \"\(bundleIdentifier.replacingOccurrences(of: "\"", with: "\\\""))\""
  }

  let name = (app.localizedName ?? "").replacingOccurrences(of: "\"", with: "\\\"")
  return "\"\(name)\""
}

func reopen(_ app: NSRunningApplication) {
  let script = "tell application \(appReference(for: app)) to reopen"
  NSAppleScript(source: script)?.executeAndReturnError(nil)
}

func targetWindow(for appElement: AXUIElement) -> AXUIElement? {
  if let focused: AXUIElement = copyAttribute(appElement, attribute: kAXFocusedWindowAttribute) {
    return focused
  }

  if let main: AXUIElement = copyAttribute(appElement, attribute: kAXMainWindowAttribute) {
    return main
  }

  if let windows: [AXUIElement] = copyAttribute(appElement, attribute: kAXWindowsAttribute), let first = windows.first {
    return first
  }

  return nil
}

func safeWindowOrigin() -> CGPoint {
  // Anchor near the top-left of the primary display. Accessibility positions
  // use a top-left origin, so drop the window below the menu bar (and any
  // notch inset) instead of tucking the title bar under it.
  let menuBarInset = NSStatusBar.system.thickness
  let margin: CGFloat = 24
  return CGPoint(x: margin, y: menuBarInset + margin)
}

func recoverWindow(for app: NSRunningApplication) -> Bool {
  let appElement = AXUIElementCreateApplication(app.processIdentifier)
  guard let window = targetWindow(for: appElement) else { return false }

  setBool(window, attribute: kAXMinimizedAttribute, value: false)
  setBool(window, attribute: "AXFullScreen", value: false)
  setBool(window, attribute: kAXMainAttribute, value: true)
  perform(window, action: kAXRaiseAction)
  setPoint(window, attribute: kAXPositionAttribute, point: safeWindowOrigin())
  perform(window, action: kAXRaiseAction)

  _ = app.activate(options: [.activateAllWindows])
  pause(0.2)
  return true
}

func recover(app: NSRunningApplication) throws -> String {
  let name = app.localizedName ?? "Unknown App"

  _ = app.activate(options: [.activateAllWindows])
  pause(0.2)

  if recoverWindow(for: app) {
    return "Recovered \(name)."
  }

  reopen(app)
  _ = app.activate(options: [.activateAllWindows])
  pause(0.35)

  if recoverWindow(for: app) {
    return "Recovered \(name) after reopening it."
  }

  throw LostWindowError.noRecoverableWindow(name)
}

// Screen frames converted into Accessibility (top-left origin) coordinates so a
// window's AXPosition can be compared against them directly. NSScreen frames use
// a bottom-left origin anchored on the primary display, so flip the Y axis.
func screenFramesInAXCoordinates() -> [CGRect] {
  let screens = NSScreen.screens
  guard let primary = screens.first(where: { $0.frame.origin == .zero }) ?? screens.first else {
    return []
  }
  let primaryHeight = primary.frame.height
  return screens.map { screen in
    let frame = screen.frame
    let axY = primaryHeight - (frame.origin.y + frame.height)
    return CGRect(x: frame.origin.x, y: axY, width: frame.width, height: frame.height)
  }
}

// Fraction (0...1) of a window's area that lands on any physical display. Screens
// never overlap, so summing per-screen intersections is safe.
func onscreenFraction(of windowRect: CGRect, screens: [CGRect]) -> CGFloat {
  let area = windowRect.width * windowRect.height
  guard area > 0 else { return 0 }

  var visible: CGFloat = 0
  for screen in screens {
    let overlap = windowRect.intersection(screen)
    if !overlap.isNull {
      visible += overlap.width * overlap.height
    }
  }
  return min(visible / area, 1)
}

// How healthy an app's front window is, from the recovery tool's point of view.
enum WindowHealth {
  case noWindow
  case minimized
  case fullScreen
  case offscreen(visibleFraction: CGFloat)
  case onscreen

  // Anything a user would describe as "lost" and want dragged back.
  var isLost: Bool {
    switch self {
    case .minimized, .offscreen:
      return true
    case .noWindow, .fullScreen, .onscreen:
      return false
    }
  }

  var label: String {
    switch self {
    case .noWindow:
      return "no standard window"
    case .minimized:
      return "minimized"
    case .fullScreen:
      return "fullscreen"
    case .offscreen(let fraction):
      return "off-screen (\(Int((fraction * 100).rounded()))% visible)"
    case .onscreen:
      return "onscreen"
    }
  }
}

// A window counts as off-screen once less than this much of it is on any display.
let onscreenVisibilityThreshold: CGFloat = 0.5

func windowHealth(for app: NSRunningApplication) -> WindowHealth {
  let appElement = AXUIElementCreateApplication(app.processIdentifier)
  guard let window = targetWindow(for: appElement) else { return .noWindow }

  if let minimized: Bool = copyAttribute(window, attribute: kAXMinimizedAttribute), minimized {
    return .minimized
  }

  if let fullScreen: Bool = copyAttribute(window, attribute: "AXFullScreen"), fullScreen {
    return .fullScreen
  }

  guard let position = copyPoint(window, attribute: kAXPositionAttribute),
        let size = copySize(window, attribute: kAXSizeAttribute) else {
    // Can't read geometry — assume it is fine rather than "fix" a window blindly.
    return .onscreen
  }

  let windowRect = CGRect(origin: position, size: size)
  let fraction = onscreenFraction(of: windowRect, screens: screenFramesInAXCoordinates())
  if fraction < onscreenVisibilityThreshold {
    return .offscreen(visibleFraction: fraction)
  }
  return .onscreen
}

func usage() {
  let text = """
  Lost Window \(lostWindowVersion) — drag stranded macOS windows back onscreen.

  Usage:
    swift bin/lost-window.swift list
    swift bin/lost-window.swift diagnose
    swift bin/lost-window.swift frontmost
    swift bin/lost-window.swift fix "App Name"
    swift bin/lost-window.swift fix-all
    swift bin/lost-window.swift version
  """

  print(text)
}

let args = Array(CommandLine.arguments.dropFirst())
guard let command = args.first else {
  usage()
  fail(LostWindowError.missingCommand)
}

do {
  switch command {
  case "version", "--version", "-v":
    print("lost-window \(lostWindowVersion)")

  case "help", "--help", "-h":
    usage()

  case "list":
    let apps = regularApps()
    guard !apps.isEmpty else { throw LostWindowError.noRegularApps }
    for app in apps {
      print(app.localizedName ?? "")
    }

  case "diagnose":
    // Read-only sweep: report which running apps have a window that looks lost
    // (minimized or mostly off-screen) so you can decide what to recover.
    guard AXIsProcessTrusted() else { throw LostWindowError.accessibilityPermissionMissing }
    let apps = regularApps()
    guard !apps.isEmpty else { throw LostWindowError.noRegularApps }
    var lostCount = 0
    for app in apps {
      let health = windowHealth(for: app)
      let marker = health.isLost ? "LOST" : "ok  "
      if health.isLost { lostCount += 1 }
      print("\(marker)  \(app.localizedName ?? "")  —  \(health.label)")
    }
    if lostCount == 0 {
      print("\nNo lost windows detected. Every app is onscreen.")
    } else {
      print("\n\(lostCount) app(s) with a lost window. Run: lost-window fix-all")
    }

  case "frontmost":
    guard AXIsProcessTrusted() else { throw LostWindowError.accessibilityPermissionMissing }
    guard let app = frontmostRegularApp() else { throw LostWindowError.frontmostAppUnavailable }
    print(try recover(app: app))

  case "fix-all":
    // Recover every app whose window is currently lost, leaving healthy
    // (onscreen / fullscreen) windows untouched so nothing gets shuffled needlessly.
    guard AXIsProcessTrusted() else { throw LostWindowError.accessibilityPermissionMissing }
    let apps = regularApps()
    guard !apps.isEmpty else { throw LostWindowError.noRegularApps }
    let lostApps = apps.filter { windowHealth(for: $0).isLost }
    guard !lostApps.isEmpty else {
      print("No lost windows detected. Nothing to recover.")
      break
    }
    var recovered = 0
    for app in lostApps {
      let name = app.localizedName ?? "Unknown App"
      do {
        print(try recover(app: app))
        recovered += 1
      } catch {
        let message = (error as? LocalizedError)?.errorDescription ?? String(describing: error)
        FileHandle.standardError.write(Data(("Skipped \(name): " + message + "\n").utf8))
      }
    }
    print("Recovered \(recovered) of \(lostApps.count) lost window(s).")

  case "fix":
    guard AXIsProcessTrusted() else { throw LostWindowError.accessibilityPermissionMissing }
    let rawName = args.dropFirst().joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
    guard !rawName.isEmpty else { throw LostWindowError.missingAppName }
    guard let target = app(named: rawName) else { throw LostWindowError.appNotFound(rawName) }
    print(try recover(app: target))

  default:
    usage()
    throw LostWindowError.missingCommand
  }
} catch {
  fail(error)
}
