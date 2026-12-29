import SwiftUI

/// Grid of every icon in the library. The device's own category is listed first.
struct IconPickerView: View {
    let selection: DeviceIcon
    let preferredCategory: DeviceCategory
    let onSelect: (DeviceIcon) -> Void

    private let columns = [GridItem(.adaptive(minimum: 52, maximum: 60), spacing: 10)]

    private var orderedCategories: [DeviceCategory] {
        [preferredCategory] + DeviceCategory.allCases.filter { $0 != preferredCategory }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(orderedCategories) { category in
                VStack(alignment: .leading, spacing: 8) {
                    Text(category.pluralName)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
                        ForEach(distinctVariants(for: category), id: \.self) { variant in
                            let icon = DeviceIcon(category: category, variant: variant)
                            IconCell(icon: icon, isSelected: isSelected(icon)) {
                                onSelect(icon)
                            }
                        }
                    }
                }
            }
        }
    }

    /// Variants in display order, skipping any that render the same as an earlier one, so the
    /// grid never shows identical-looking icons.
    private func distinctVariants(for category: DeviceCategory) -> [Int] {
        var seen = Set<String>()
        return IconLibrary.displayOrder(for: category).filter { variant in
            seen.insert(DeviceIcon(category: category, variant: variant).appearanceID).inserted
        }
    }

    /// Matches by category and appearance, so a stored variant that was hidden as a duplicate
    /// still highlights the icon that looks the same.
    private func isSelected(_ icon: DeviceIcon) -> Bool {
        icon.category == selection.category && icon.appearanceID == selection.appearanceID
    }
}

private struct IconCell: View {
    let icon: DeviceIcon
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            // The image insets its own symbol, so it nearly fills the cell.
            DeviceIconView(icon: icon, size: 44)
                .foregroundStyle(isSelected ? Color.accentColor : Color.primary)
                .frame(width: 52, height: 52)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isSelected ? Color.accentColor.opacity(0.14)
                              : Color.primary.opacity(isHovering ? 0.08 : 0.04))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 2)
                )
                .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .help(icon.variantName)
        .accessibilityLabel("\(icon.category.displayName), \(icon.variantName)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview("Icon Picker") {
    ScrollView {
        IconPickerView(selection: DeviceIcon(category: .headphones, variant: 1),
                       preferredCategory: .headphones) { _ in }
            .padding()
    }
    .frame(width: 420, height: 600)
}
