import SwiftUI

internal struct ToastInteractingView: View {

  @ObservedObject var model: ToastModel
  let manager: ToastManager
  @GestureState private var yOffset: CGFloat?
  @State private var dismissTask: Task<Void, any Error>?

  private var isDragging: Bool { yOffset != nil }

  var body: some View {
    main
      ._onChange(of: isDragging) { _, newValue in
        if newValue {
          dismissTask?.cancel()
          dismissTask = nil
        }
      }
      ._onChange(of: model.duration == nil, initial: true) { _, newValue in
        startDismissTask()
      }
  }

  @MainActor
  private var main: some View {
    ToastView(model: model, onButtonTap: { manager.handleButtonTap(on: model) })
      // With a button, VoiceOver keeps the message and the button as separate elements.
      .modifier(ToastTapAccessibility(hint: model.onTap == nil ? nil : model.accessibilityHint,
                                      isTappable: model.onTap != nil && model.button == nil,
                                      action: handleTap))
      // The gaps around the icon and the text belong to the toast as well.
      .contentShape(Rectangle())
      .offset(y: yOffset ?? 0)
      .gesture(dragGesture)
      .animation(.spring, value: isDragging)
  }

  private func handleTap() {
    guard model.onTap != nil else { return }
    dismissTask?.cancel()
    dismissTask = nil
    manager.handleTap(on: model)
  }

  @MainActor
  private var dragGesture: some Gesture {
    DragGesture(minimumDistance: 0)
      .updating($yOffset) { value, state, _ in
        let translation = value.translation.height
        if model.duration == nil {
          state = translation * 0.5
        } else {
          let isTopPosition = manager.position == .top
          let shouldReduceTranslation = (isTopPosition && translation > 0) || (!isTopPosition && translation < 0)
          state = shouldReduceTranslation ? translation * 0.5 : translation
        }
      }
      .onEnded { value in
        // The drag starts at distance 0 and claims the touch, so a separate tap gesture never fires on
        // iOS 27. A touch that hardly moved is the tap.
        if model.onTap != nil, ToastTouch.isTap(value.translation) {
          handleTap()
          return
        }
        if model.duration == nil { return }
        // A button tap may have dismissed the toast already; don't restart its timer.
        guard manager.models.contains(where: { $0 === model }) else { return }
        let threshold: CGFloat = 48 / 2
        let draggedAmount = manager.position == .top ? -value.translation.height : value.translation.height
        if draggedAmount > threshold {
          manager.remove(model)
        } else {
          startDismissTask()
        }
      }
  }

  private func startDismissTask() {
    dismissTask?.cancel()
    dismissTask = Task {
      await manager.startRemovalTask(for: model)
    }
  }
}

/// Tells a tap from the start of a swipe.
internal enum ToastTouch {
  /// How far a finger may move during a tap, in points. Swiping the toast away takes 24.
  static let tapTolerance: CGFloat = 10

  static func isTap(_ translation: CGSize) -> Bool {
    abs(translation.width) <= tapTolerance && abs(translation.height) <= tapTolerance
  }
}

/// Exposes a tappable toast to VoiceOver as one button with an optional hint and activation action.
private struct ToastTapAccessibility: ViewModifier {
  let hint: String?
  let isTappable: Bool
  let action: () -> Void

  @ViewBuilder
  func body(content: Content) -> some View {
    if isTappable {
      content
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(hint ?? "")
        .accessibilityAction { action() }
    } else {
      content
    }
  }
}
