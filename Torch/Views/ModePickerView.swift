import SwiftUI

struct ModePickerView: View {
    let selectedMode: TorchMode
    let isOn: Bool
    let onSelect: (TorchMode) -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text("Mode")
                .font(.headline)
                .foregroundColor(isOn ? .black : .white)

            HStack(spacing: 12) {
                ForEach(TorchMode.allCases) { mode in
                    ModeButton(
                        mode: mode,
                        isSelected: selectedMode == mode,
                        isOn: isOn,
                        action: { onSelect(mode) }
                    )
                }
            }
        }
    }
}

struct ModeButton: View {
    let mode: TorchMode
    let isSelected: Bool
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: mode.icon)
                    .font(.system(size: 20))

                Text(mode.rawValue)
                    .font(.caption2)
            }
            .frame(width: 70, height: 60)
            .background(isSelected ? Color.blue : (isOn ? Color.gray.opacity(0.2) : Color.gray.opacity(0.3)))
            .foregroundColor(isOn ? .black : .white)
            .cornerRadius(8)
        }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()

        ModePickerView(
            selectedMode: .normal,
            isOn: false,
            onSelect: { _ in }
        )
    }
}
