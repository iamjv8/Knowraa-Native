import SwiftUI

struct KMarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        let scaleX = rect.width / 32
        let scaleY = rect.height / 32

        var path = Path()
        path.move(to: CGPoint(x: 6 * scaleX, y: 4 * scaleY))
        path.addLine(to: CGPoint(x: 6 * scaleX, y: 28 * scaleY))
        path.addLine(to: CGPoint(x: 12 * scaleX, y: 28 * scaleY))
        path.addLine(to: CGPoint(x: 12 * scaleX, y: 18 * scaleY))
        path.addLine(to: CGPoint(x: 22 * scaleX, y: 28 * scaleY))
        path.addLine(to: CGPoint(x: 30 * scaleX, y: 28 * scaleY))
        path.addLine(to: CGPoint(x: 18 * scaleX, y: 15 * scaleY))
        path.addLine(to: CGPoint(x: 28 * scaleX, y: 4 * scaleY))
        path.addLine(to: CGPoint(x: 20 * scaleX, y: 4 * scaleY))
        path.addLine(to: CGPoint(x: 12 * scaleX, y: 13 * scaleY))
        path.addLine(to: CGPoint(x: 12 * scaleX, y: 4 * scaleY))
        path.closeSubpath()
        return path
    }
}
