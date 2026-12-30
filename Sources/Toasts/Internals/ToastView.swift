import SwiftUI

internal struct ToastView: View {
  @ObservedObject var model: ToastModel
  var onButtonTap: () -> Void = {}
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.sizeCategory) private var sizeCategory
  /// 16 and 19 points at the default text size, like `.callout`.
  @ScaledMetric(relativeTo: .callout) private var fontSize: CGFloat = 16
  @ScaledMetric(relativeTo: .callout) private var iconSize: CGFloat = 19

  private var isDark: Bool { colorScheme == .dark }
  /// At the accessibility sizes a message beside a button would wrap after every word.
  private var isStacked: Bool { sizeCategory.isAccessibilityCategory }

  var body: some View {
    main
      .font(.system(size: fontSize, weight: .medium))
      // The height follows the text; 48 points is the height of one line at the default size.
      .frame(minHeight: 48)
      .fixedSize(horizontal: false, vertical: true)
      .modifier(ToastBackgroundModifier(isDark: isDark))
  }

  @ViewBuilder
  private var main: some View {
    if isStacked {
      VStack(alignment: .leading, spacing: 0) {
        messageRow(isTrailingEdge: true)
        if let button = model.button {
          buttonView(button, margins: EdgeInsets(top: 0, leading: 14, bottom: 14, trailing: 14))
        }
      }
    } else {
      HStack(spacing: 10) {
        messageRow(isTrailingEdge: model.button == nil)
        if let button = model.button {
          buttonView(button, margins: EdgeInsets(top: 10, leading: 0, bottom: 10, trailing: 10))
            .fixedSize(horizontal: true, vertical: false)
        }
      }
    }
  }

  private func messageRow(isTrailingEdge: Bool) -> some View {
    HStack(spacing: 10) {
      if let icon = model.icon {
        icon
          .frame(width: iconSize, height: iconSize)
          .padding(.leading, 15)
      } else {
        Color.clear
          .frame(width: 14, height: 0)
      }
      Text(model.message)
        .lineLimit(isStacked ? 6 : 5)
        .truncationMode(.tail)
        .padding(.vertical, 10)
        .id(model.message)
        .transition(.asymmetric(
            insertion: .opacity
                .animation(.spring(duration: 0.3).delay(0.3)),
            removal: .opacity
                .animation(.spring(duration: 0.3))
        ))
      if isTrailingEdge {
        Color.clear
          .frame(width: 14, height: 0)
      }
    }
  }

  /// The margins belong to the button's tap area, so that it is as high as the toast.
  private func buttonView(_ button: ToastButton, margins: EdgeInsets) -> some View {
    Button {
      onButtonTap()
    } label: {
      Text(button.title)
        ._foregroundColor(button.color)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .frame(minWidth: 64, minHeight: 28)
        ._background {
          Capsule()
            .fill(button.color.opacity(isDark ? 0.15 : 0.07))
        }
        .padding(margins)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityHint(button.accessibilityHint ?? "")
  }
}

// MARK: - Conditional Background Modifier

private struct ToastBackgroundModifier: ViewModifier {
  let isDark: Bool
  /// A capsule at one line's height. A taller toast keeps these corners, because those of a capsule
  /// would cut into its text.
  private let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)

  func body(content: Content) -> some View {
    if #available(iOS 26, *) {
      content
        // The toast window passes touches on where nothing is drawn, and it can't see glass. Without this
        // barely visible fill, only the letters, the icon and the button would react.
        ._background {
          shape.fill(Color.primary.opacity(0.02))
        }
        .glassEffect(.regular, in: shape)
    } else {
      content
        ._background {
          shape.fill(Color.toastBackground)
        }
        .compositingGroup()
        .shadow(color: .primary.opacity(isDark ? 0.0 : 0.1), radius: 16, y: 8.0)
    }
  }
}

@available(iOS 17.0, *)
#Preview {
  let group = VStack {
    ToastView(
      model: .init(
        value:
          .init(
            icon: Image(systemName: "info.circle"),
            message: "This is a toast message",
            button: .init(title: "Action", color: .red, action: {})
          )
      )
    )
    ToastView(
      model: .init(
        value:
          .init(
            icon: Image(systemName: "info.circle"),
            message: "This is a toast message",
            button: .init(title: "Action", action: {})
          )
      )
    )
    ToastView(
      model: .init(
        value:
          .init(
            icon: Image(systemName: "info.circle"),
            message: "This is a toast message",
            button: nil
          )
      )
    )
    ToastView(
      model: .init(
        value:
          .init(
            icon: nil,
            message: "This is a toast message",
            button: nil
          )
      )
    )
    ToastView(
      model: .init(
        value:
          .init(
            icon: nil,
            message: "Copied",
            button: nil
          )
      )
    )
  }
  return VStack {
    group
    group
      .padding(20)
      .background {
        Color.black
      }
      .environment(\.colorScheme, .dark)
  }
}
