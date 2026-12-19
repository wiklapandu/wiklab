import SwiftUI

struct HistoryListView: View {
    @Bindable var vm: HistoryViewModel
    let onPaste: (ClipItem) -> Void
    @FocusState private var searchFocused: Bool

    /// Height of everything except the list and the preview image: header, search, chips, dividers, footer,
    /// plus the preview's own divider and padding (22).
    private static let chromeHeight: CGFloat = 225
    private static let minListHeight: CGFloat = 120

    var body: some View {
        let items = vm.items, total = vm.store.count
        GeometryReader { g in
            // The image preview takes up to 200 pt, but only when the list still keeps its minimum height.
            let room = g.size.height - Self.chromeHeight - Self.minListHeight
            let previewName = vm.selected(in: items).flatMap { $0.kind == .image ? $0.imageFileName : nil }
            VStack(spacing: 0) {
                header
                search.padding(.top, 4).padding(.horizontal, 16).padding(.bottom, 10)
                chips.padding(.horizontal, 16).padding(.bottom, 12)
                list(items, total: total)
                if let previewName, room >= 90 {
                    WKDivider()
                    ImagePreview(name: previewName).frame(height: min(200, room)).padding(10)
                }
                WKDivider()
                footer(total)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .chunkyCard(radius: 22)
        // Resize handles: right edge = width, corner = both (the footer handles height).
        .overlay(alignment: .trailing) { WindowDragArea(mode: .resize(width: true, height: false)).frame(width: 6) }
        .overlay(alignment: .bottomTrailing) { WindowDragArea(mode: .resize(width: true, height: true)).frame(width: 16, height: 16) }
        .chunkyShadowRoom()
        .onChange(of: vm.focusTick) { searchFocused = true }
        .onAppear { searchFocused = true }
        .onChange(of: vm.store.revision) { vm.refresh() }
    }

    private var header: some View {
        HStack(spacing: 8) {
            // Everything but the buttons drags the panel (the drag area would swallow button clicks).
            HStack(spacing: 8) {
                LogoTile(size: 30)
                Text("Wiklab").font(.wkDisplay(20)).foregroundStyle(.wkText)
                Spacer()
                if vm.confirmingClear {
                    Text(verbatim: "Delete all \(vm.store.count)?").font(.wkUI(13, .semibold)).foregroundStyle(.wkText)
                } else {
                    Text(verbatim: "\(vm.store.count) clips").font(.wkUI(13, .semibold)).foregroundStyle(.wkMuted)
                    KeyCap(vm.shortcutText, .accent)
                }
            }
            .frame(maxHeight: .infinity)
            .overlay(WindowDragArea(mode: .move))
            if vm.confirmingClear {
                Button("Delete") { vm.clearAll() }.buttonStyle(ChunkyButtonStyle(kind: .accent, height: 30))
                Button("Cancel") { vm.confirmingClear = false }.buttonStyle(ChunkyButtonStyle(kind: .plain, height: 30))
            } else if vm.store.count > 0 {
                Button { vm.confirmingClear = true } label: {
                    Image(systemName: "trash").fontWeight(.bold).foregroundStyle(.wkMuted)
                        .frame(width: 32, height: 32)
                        .background(RoundedRectangle(cornerRadius: 10).fill(.wkElevated))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Clear history")
                .accessibilityLabel("Clear history")
            }
        }
        .padding(.horizontal, 16).frame(height: 56)
    }

    private var search: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").fontWeight(.bold).foregroundStyle(.wkPrimarySolid)
            TextField("Search everything you copied…", text: $vm.query)
                .textFieldStyle(.plain).font(.wkUI(15)).foregroundStyle(.wkText)
                .focused($searchFocused)
            KeyCap("⌘F", .muted)
        }
        .padding(.horizontal, 12).frame(height: 44)
        .chunkyCard(radius: 12, fill: WKColor.wkSurface)
        .chunkyShadowRoom()
    }

    @Environment(\.wkTheme) private var theme

    private var chips: some View {
        HStack(spacing: 8) {
            ForEach(HistoryFilter.allCases, id: \.self) { f in
                let active = vm.filter == f
                Button { vm.filter = f } label: {
                    Text(f.rawValue).font(.wkUI(13, .bold))
                        .foregroundStyle(active ? AnyShapeStyle(.wkOnPrimary) : AnyShapeStyle(.wkText))
                        .padding(.horizontal, 14).frame(height: 30)
                        .background {
                            Capsule().fill(active ? AnyShapeStyle(.wkPrimary) : AnyShapeStyle(.wkElevated))
                                .overlay(Capsule().strokeBorder(active && !theme.simpleButtons ? AnyShapeStyle(.wkOutline) : AnyShapeStyle(Color.clear), lineWidth: 2))
                        }
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
    }

    private func list(_ items: [ClipItem], total: Int) -> some View {
        Group {
            if items.isEmpty {
                VStack(spacing: 6) {
                    Text(total == 0 ? "Copy something to get started." : "Nothing matches")
                        .font(.wkDisplay(20).weight(.semibold)).foregroundStyle(.wkText)
                    if total > 0 {
                        Text("Try another word, or clear the filter.").font(.wkUI(13)).foregroundStyle(.wkMuted)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 4) {
                            ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                                ClipRowView(item: item, index: i, selected: i == vm.selectedIndex) { vm.delete(item) }
                                    .id(item.id)
                                    .onTapGesture { vm.selectedIndex = i; onPaste(item) }   // one click pastes
                            }
                        }
                        .padding(8)
                    }
                    .onChange(of: vm.selectedIndex) {
                        if items.indices.contains(vm.selectedIndex) { proxy.scrollTo(items[vm.selectedIndex].id) }
                    }
                }
            }
        }
    }

    private func footer(_ total: Int) -> some View {
        HStack(spacing: 14) {
            // The delete hint drops out when the panel is too narrow for all four.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 14) { hint("↵", "Paste"); hint("⌘1–9", "Pick"); hint("⌘⌫", "Delete"); hint("esc", "Close") }
                HStack(spacing: 14) { hint("↵", "Paste"); hint("⌘1–9", "Pick"); hint("esc", "Close") }
            }
            Spacer(minLength: 0)
            Text(vm.toast ?? "\(total) of \(Preferences.maxItems)")
                .font(.wkMono(12)).foregroundStyle(.wkMuted)
        }
        .padding(.horizontal, 16).frame(height: 42).background(.wkElevated)
        .overlay(WindowDragArea(mode: .resize(width: false, height: true)))   // drag the footer to change the height
    }

    private func hint(_ key: String, _ label: String) -> some View {
        HStack(spacing: 5) { KeyCap(key, .muted); Text(label).font(.wkUI(12)).foregroundStyle(.wkMuted) }
    }
}

/// Large preview of the selected image clip, decoded off the main thread at the size it is shown.
private struct ImagePreview: View {
    let name: String
    @State private var image: NSImage?

    var body: some View {
        ZStack {
            if let image {
                Image(nsImage: image).resizable().scaledToFit().padding(6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .chunkyCard(radius: 12, fill: WKColor.wkSurface)
        .chunkyShadowRoom()
        .accessibilityLabel("Image preview")
        .task(id: name) {
            image = nil
            image = await ImageStore.thumbnail(name, maxPoints: 480)
        }
    }
}
