import SwiftUI

extension Font {
  // Brand wordmark — Plus Jakarta Sans when bundled, system fallback otherwise
  static let knowraaWordmark = Font.custom("PlusJakartaSans-SemiBold", size: 18)

  // Typography scale (Inter when available, SF Pro system fallback)
  static let knowraaDisplay = inter(34, weight: .bold)
  static let knowraaPageTitle = inter(30, weight: .bold)
  static let knowraaSectionTitle = inter(22, weight: .semibold)
  static let knowraaCardTitle = inter(18, weight: .medium)
  static let knowraaBodyLg = inter(16, weight: .regular)
  static let knowraaBodyMd = inter(15, weight: .regular)
  static let knowraaBodySm = inter(13, weight: .regular)
  static let knowraaCaption = inter(13, weight: .regular)
  static let knowraaMonoSm = Font.system(size: 12, weight: .regular, design: .monospaced)
  static let knowraaLabel = inter(11, weight: .medium)

  // Legacy aliases
  static let knowraaDisplayLg = knowraaPageTitle
  static let knowraaDisplaySm = knowraaSectionTitle

  private static func inter(_ size: CGFloat, weight: Font.Weight) -> Font {
    Font.system(size: size, weight: weight, design: .default)
  }
}
