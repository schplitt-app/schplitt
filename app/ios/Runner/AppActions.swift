import AppIntents
import Flutter

/// Hands app actions from Siri and Shortcuts (ADR 0012) to Dart on the
/// channel `de.schepel.schplitt/app_actions`, as AppActionsBridge.kt does on
/// Android, so they use the app's session and database.
enum AppActionsBridge {
  private static let channelName = "de.schepel.schplitt/app_actions"

  @MainActor private static var channel: FlutterMethodChannel?
  @MainActor private static var ready = false
  @MainActor private static var waiting: [CheckedContinuation<FlutterMethodChannel, Never>] = []

  /// Called for the app's engine once it runs.
  @MainActor static func attach(messenger: FlutterBinaryMessenger) {
    let created = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    ready = false
    created.setMethodCallHandler { call, result in
      guard call.method == "ready" else {
        result(FlutterMethodNotImplemented)
        return
      }
      ready = true
      result(nil)
      let calls = waiting
      waiting.removeAll()
      calls.forEach { $0.resume(returning: created) }
    }
    channel = created
  }

  /// Runs [method] in Dart and returns its answer; throws Dart's refusal.
  @available(iOS 16.0, *)
  @MainActor static func call(_ method: String, _ arguments: [String: Any?]) async throws -> Any? {
    let channel: FlutterMethodChannel
    if ready, let current = self.channel {
      channel = current
    } else {
      channel = await withCheckedContinuation { waiting.append($0) }
    }
    return try await withCheckedThrowingContinuation { continuation in
      channel.invokeMethod(method, arguments: arguments.compactMapValues { $0 }) { answer in
        if let error = answer as? FlutterError {
          continuation.resume(throwing: AppActionError(message: error.message ?? error.code))
        } else if answer as? NSObject === FlutterMethodNotImplemented {
          continuation.resume(throwing: AppActionError(message: "\(method) is not available"))
        } else {
          continuation.resume(returning: answer)
        }
      }
    }
  }
}

/// Dart refused the action; the message is for the user.
@available(iOS 16.0, *)
struct AppActionError: Error, CustomLocalizedStringResourceConvertible {
  let message: String

  var localizedStringResource: LocalizedStringResource { "\(message)" }
}

/// "Rom 2027: you get back 20.00 EUR."
private func balanceText(_ group: [String: Any]) -> String {
  let name = group["name"] as? String ?? ""
  let currency = group["currency"] as? String ?? ""
  let balance = group["balance"] as? String ?? "0"
  if balance.hasPrefix("-") {
    return "\(name): you owe \(balance.dropFirst()) \(currency)."
  }
  return "\(name): you get back \(balance) \(currency)."
}

@available(iOS 16.0, *)
struct ShowBalancesIntent: AppIntent {
  static var title: LocalizedStringResource = "Show balances"
  static var description = IntentDescription(
    "What you owe or get back in each of your Schplitt groups.")
  // The app's engine runs with its window; Siri opens it.
  static var openAppWhenRun = true

  @MainActor
  func perform() async throws -> some IntentResult & ProvidesDialog {
    let groups = try await AppActionsBridge.call("listGroups", [:]) as? [[String: Any]] ?? []
    let text = groups.isEmpty
      ? "You have no groups yet."
      : groups.map(balanceText).joined(separator: "\n")
    return .result(dialog: "\(text)")
  }
}

@available(iOS 16.0, *)
struct AddExpenseIntent: AppIntent {
  static var title: LocalizedStringResource = "Add an expense"
  static var description = IntentDescription(
    "Records an expense you paid that everyone in the group shares equally, dated today.")
  static var openAppWhenRun = true

  @Parameter(title: "What for")
  var title: String

  @Parameter(title: "Amount", description: "In the group's currency, such as 42.50.")
  var amount: String

  @Parameter(title: "Group", description: "Leave it out if you have only one group.")
  var group: String?

  @MainActor
  func perform() async throws -> some IntentResult & ProvidesDialog {
    let answer = try await AppActionsBridge.call(
      "addExpense", ["title": title, "amount": amount, "group": group]) as? [String: Any] ?? [:]
    let amount = answer["amount"] as? String ?? amount
    let currency = answer["currency"] as? String ?? ""
    let group = answer["group"] as? String ?? ""
    return .result(dialog: "Added \(amount) \(currency) for \(title) in \(group).")
  }
}

@available(iOS 17.0, *)
struct SchplittShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: AddExpenseIntent(),
      phrases: ["Add an expense in \(.applicationName)"],
      shortTitle: "Add an expense",
      systemImageName: "plus.circle")
    AppShortcut(
      intent: ShowBalancesIntent(),
      phrases: ["Show my balances in \(.applicationName)"],
      shortTitle: "Show balances",
      systemImageName: "eurosign.circle")
  }
}
