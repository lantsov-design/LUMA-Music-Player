import AppKit
import SwiftUI

@MainActor
final class WindowPresentationController: ObservableObject {
    private weak var window: NSWindow?
    private var mainFrame: NSRect?
    private var mainMinimumSize: NSSize?
    private var mainStyleMask: NSWindow.StyleMask?
    private var mainTitlebarTransparency: Bool?
    private var mainBackgroundColor: NSColor?
    private var mainIsOpaque: Bool?
    private var mainHasShadow: Bool?
    private var wasMovableByBackground = false

    func attach(_ window: NSWindow?) {
        guard let window else { return }
        self.window = window
    }

    func showMiniPlayer() {
        guard let window else { return }

        mainFrame = window.frame
        mainMinimumSize = window.minSize
        mainStyleMask = window.styleMask
        mainTitlebarTransparency = window.titlebarAppearsTransparent
        mainBackgroundColor = window.backgroundColor
        mainIsOpaque = window.isOpaque
        mainHasShadow = window.hasShadow
        wasMovableByBackground = window.isMovableByWindowBackground

        window.titlebarAppearsTransparent = true
        window.styleMask.remove(.titled)
        window.styleMask.remove(.fullSizeContentView)
        window.styleMask.remove(.resizable)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.minSize = NSSize(width: WindowLayout.miniWidth, height: WindowLayout.miniHeight)
        window.isMovableByWindowBackground = true
        setStandardButtons(hidden: true, in: window)

        let frame = centeredFrame(
            size: NSSize(width: WindowLayout.miniWidth, height: WindowLayout.miniHeight),
            around: window.frame,
            visibleFrame: window.screen?.visibleFrame
        )
        window.setFrame(frame, display: true, animate: true)
    }

    func restoreMainWindow() {
        guard let window else { return }

        if let mainStyleMask {
            window.styleMask = mainStyleMask
        }
        window.titlebarAppearsTransparent = mainTitlebarTransparency ?? true
        window.backgroundColor = mainBackgroundColor ?? .windowBackgroundColor
        window.isOpaque = mainIsOpaque ?? true
        window.hasShadow = mainHasShadow ?? true
        window.minSize = mainMinimumSize ?? NSSize(
            width: WindowLayout.minimumWidth,
            height: WindowLayout.minimumHeight
        )
        window.isMovableByWindowBackground = wasMovableByBackground
        setStandardButtons(hidden: false, in: window)

        let frame = mainFrame ?? window.frame
        window.setFrame(frame, display: true, animate: true)
        mainFrame = nil
        mainMinimumSize = nil
        mainStyleMask = nil
        mainTitlebarTransparency = nil
        mainBackgroundColor = nil
        mainIsOpaque = nil
        mainHasShadow = nil
    }

    private func setStandardButtons(hidden: Bool, in window: NSWindow) {
        [
            NSWindow.ButtonType.closeButton,
            .miniaturizeButton,
            .zoomButton
        ].forEach { window.standardWindowButton($0)?.isHidden = hidden }
    }

    private func centeredFrame(size: NSSize, around frame: NSRect, visibleFrame: NSRect?) -> NSRect {
        var result = NSRect(
            x: frame.midX - size.width / 2,
            y: frame.midY - size.height / 2,
            width: size.width,
            height: size.height
        )

        guard let visibleFrame else { return result }
        result.origin.x = min(max(result.origin.x, visibleFrame.minX), visibleFrame.maxX - size.width)
        result.origin.y = min(max(result.origin.y, visibleFrame.minY), visibleFrame.maxY - size.height)
        return result
    }
}

struct WindowDragRegion: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        WindowDragView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class WindowDragView: NSView {
        override func mouseDown(with event: NSEvent) {
            window?.performDrag(with: event)
        }
    }
}

struct WindowAccessor: NSViewRepresentable {
    let onWindowChange: (NSWindow?) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = WindowTrackingView()
        view.onWindowChange = onWindowChange
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        guard let view = nsView as? WindowTrackingView else { return }
        view.onWindowChange = onWindowChange
        onWindowChange(view.window)
    }

    private final class WindowTrackingView: NSView {
        var onWindowChange: ((NSWindow?) -> Void)?

        override var intrinsicContentSize: NSSize { .zero }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            onWindowChange?(window)
        }
    }
}
