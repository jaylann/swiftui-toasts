import Foundation
import SwiftUI

/// Represents a toast notification with customizable content and behavior.
public struct ToastValue {
  internal var icon: AnyView?
  internal var message: String
  internal var button: ToastButton?
  /// If nil, the toast will persist and not disappear. Used when displaying a loading toast.
  internal var duration: TimeInterval?
  /// Runs when the toast body is tapped; the toast is dismissed right after.
  internal var onTap: (@MainActor () -> Void)?
  /// VoiceOver hint describing what tapping the toast does. Only used when `onTap` is set.
  internal var accessibilityHint: String?

  /// Creates a new toast with the specified content and behavior.
  ///
  /// - Parameters:
  ///   - icon: An optional view to display as an icon in the toast.
  ///   - message: The text content of the toast.
  ///   - button: An optional action button to display in the toast.
  ///   - duration: How long the toast should be displayed before automatically dismissing, in seconds. Clamped between 0 and 10 seconds. Default is 3.0.
  ///   - onTap: An optional action for tapping the toast itself. The toast is dismissed with it.
  ///     Without a `button`, the toast is exposed to VoiceOver as a button. Together with a `button`,
  ///     give both the same action, so that a tap that misses the button still does what it says.
  ///   - accessibilityHint: An optional VoiceOver hint for `onTap`, such as "Opens the pass".
  public init(
    icon: (any View)? = nil,
    message: String,
    button: ToastButton? = nil,
    duration: TimeInterval = 3.0,
    onTap: (@MainActor () -> Void)? = nil,
    accessibilityHint: String? = nil
  ) {
    self.icon = icon.map { AnyView($0) }
    self.message = message
    self.button = button
    self.duration = min(max(0, duration), 10)
    self.onTap = onTap
    self.accessibilityHint = accessibilityHint
  }
  @_disfavoredOverload
  internal init(
    icon: (any View)? = nil,
    message: String,
    button: ToastButton? = nil,
    duration: TimeInterval? = nil
  ) {
    self.icon = icon.map { AnyView($0) }
    self.message = message
    self.button = button
    self.duration = duration
  }
}

/// Represents an action button that can be displayed within a toast.
public struct ToastButton {
  /// The text to display on the button.
  public var title: String

  /// The color of the button text.
  public var color: Color

  /// VoiceOver hint describing what the button does, such as "Opens the pass".
  public var accessibilityHint: String?

  /// The action to perform when the button is tapped.
  public var action: () -> Void

  /// Creates a new toast button with the specified title, color, hint, and action.
  ///
  /// - Parameters:
  ///   - title: The text to display on the button.
  ///   - color: The color of the button text. Default is `.primary`.
  ///   - accessibilityHint: An optional VoiceOver hint for the button. The title stays its label.
  ///   - action: The closure to execute when the button is tapped.
  public init(
    title: String,
    color: Color = .primary,
    accessibilityHint: String? = nil,
    action: @escaping () -> Void
  ) {
    self.title = title
    self.color = color
    self.accessibilityHint = accessibilityHint
    self.action = action
  }
}
