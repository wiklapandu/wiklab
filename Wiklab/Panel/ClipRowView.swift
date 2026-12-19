import AppKit
import SwiftUI

struct ClipRowView: View {
    let item: ClipItem
    let index: Int
    let selected: Bool
    let onDelete: () -> Void
    @State private var thumb: NSImage?
    @State private var hover = false

    private static let relative: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter(); f.unitsStyle = .short; return f
    }()

    private var isCode: Bool {
        let t = item.text ?? ""
        return item.kind != .image && (!t.contains(" ") || t.hasPrefix("$") || t.hasPrefix("git "))
    }

    var body: some View {
        HStack(spacing: 10) {
            tileView
            VStack(alignment: .leading, spacing: 3) {
                Text(item.displayTitle)
                    .font(item.kind == .link || isCode ? .wkMono(14) : .wkUI(14, .medium))
                    .foregroundStyle(selected ? AnyShapeStyle(.wkSelectionText) : AnyShapeStyle(.wkText))
                    .lineLimit(1).truncationMode(item.kind == .link ? .middle : .tail)
                HStack(spacing: 6) {
                    Text(subtitle).font(.wkUI(12)).foregroundStyle(selected ? AnyShapeStyle(.wkSelectionMuted) : AnyShapeStyle(.wkMuted))
                    if item.isCut { cutBadge }
                }
            }
            Spacer(minLength: 8)
            if hover || selected {
                Button(action: onDelete) {
                    Image(systemName: "trash").font(.system(size: 12, weight: .bold))
                        .foregroundStyle(selected ? AnyShapeStyle(.wkSelectionText) : AnyShapeStyle(.wkMuted))
                        .frame(width: 26, height: 26).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Remove from history")
                .accessibilityLabel("Remove from history")
            }
            if index < 9 { KeyCap("⌘\(index + 1)", selected ? .onSelection : .muted) }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(selected ? AnyShapeStyle(.wkSelection) : AnyShapeStyle(Color.clear)))
        .contentShape(Rectangle())
        .onHover { hover = $0 }
        .task(id: item.imageFileName) {
            guard item.kind == .image, let name = item.imageFileName else { return }
            thumb = await ImageStore.thumbnail(name, maxPoints: 38)
        }
    }

    private var subtitle: String {
        let when = Self.relative.localizedString(for: item.createdAt, relativeTo: .now)
        guard let src = item.sourceAppName else { return when }
        return "\(src) · \(when)"
    }

    /// An image clip shows its thumbnail in the theme's outline; everything else shows the kind icon.
    @ViewBuilder private var tileView: some View {
        if let thumb {
            Image(nsImage: thumb).resizable().scaledToFill().frame(width: 38, height: 38)
                .chunkyCard(radius: 10, fill: WKColor.wkSurface)
                .frame(width: 42, height: 42)
        } else {
            ClipKindIcon(kind: item.kind, size: 42)
        }
    }

    private var cutBadge: some View {
        HStack(spacing: 3) {
            Image(systemName: "scissors").font(.system(size: 9, weight: .bold))
            Text("CUT").font(.wkMono(10, .semibold))
        }
        .foregroundStyle(.wkOnAccent)
        .padding(.horizontal, 6).frame(height: 18)
        .background(RoundedRectangle(cornerRadius: 6).fill(.wkHighlight))
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.wkOutline, lineWidth: 1.5))
    }
}
