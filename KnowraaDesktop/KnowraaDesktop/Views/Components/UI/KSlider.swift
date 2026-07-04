import SwiftUI

struct KSlider<Value: BinaryFloatingPoint>: View where Value.Stride: BinaryFloatingPoint {
    let label: String
    @Binding var value: Value
    let range: ClosedRange<Value>
    let step: Value.Stride
    let unit: String
    var help: String?

    init(
        label: String,
        value: Binding<Value>,
        range: ClosedRange<Value>,
        step: Value.Stride,
        unit: String,
        help: String? = nil
    ) {
        self.label = label
        self._value = value
        self.range = range
        self.step = step
        self.unit = unit
        self.help = help
    }

    var body: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.xs) {
            HStack(spacing: KnowraaSpacing.xs) {
                Text(label)
                    .font(.knowraaBodySm)
                    .foregroundStyle(Color.textSecondary)

                if let help {
                    KInfoTip(text: help)
                }

                Spacer()

                Text(currentValueText)
                    .font(.knowraaMonoSm)
                    .foregroundStyle(Color.textMuted)
            }

            Slider(value: $value, in: range, step: step)
                .tint(Color.knowraaTeal)
                .controlSize(.small)
        }
    }

    private var currentValueText: String {
        let valueText = String(format: KSliderFormat.value, Double(value))
        return unit.isEmpty ? valueText : "\(valueText) \(unit)"
    }
}

extension KSlider where Value == Double {
    init(
        label: String,
        value: Binding<Int>,
        range: ClosedRange<Int>,
        step: Int,
        unit: String,
        help: String? = nil
    ) {
        self.init(
            label: label,
            value: Binding<Double>(
                get: { Double(value.wrappedValue) },
                set: { value.wrappedValue = Int($0) }
            ),
            range: Double(range.lowerBound)...Double(range.upperBound),
            step: Double(step),
            unit: unit,
            help: help
        )
    }
}

private enum KSliderFormat {
    static let value = "%.0f"
}
