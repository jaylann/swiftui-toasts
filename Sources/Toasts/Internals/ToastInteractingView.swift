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
    ToastView(model: model)
      .modifier(ToastTapAccessibility(hint: model.onTap == nil ? nil : model.accessibilityHint,
                                      isTappable: model.onTap != nil,
                                      action: handleTap))
      .offset(y: yOffset ?? 0)
      .gesture(dragGesture)
      // The drag starts at distance 0, so a plain `.onTapGesture` would never see the touch.
      // A simultaneous tap still fails once the finger moves, so swipe-to-dismiss is unaffected.
      .simultaneousGesture(TapGesture().onEnded { handleTap() })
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
        if model.duration == nil { return }
        // A tap that already dismissed the toast also ends this drag; don't restart its timer.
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
