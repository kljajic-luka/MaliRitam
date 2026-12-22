// Makes the shipped shore pictures from the accepted paintings. See README.md beside this file.
// swift make_shore_art.swift <folder with Day.png and Night.png> <Assets.xcassets/Scene> <quality 0..1>
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation

let input = URL(fileURLWithPath: CommandLine.arguments[1])
let catalog = URL(fileURLWithPath: CommandLine.arguments[2])
let quality = Double(CommandLine.arguments[3]) ?? 0.8
let context = CIContext(options: [.workingColorSpace: NSNull(), .outputColorSpace: NSNull()])

/// Copies a soft-edged round patch of the painting to another place in it. Positions and radius are shares of the side.
func copyPatch(_ image: CIImage, from: CGPoint, to: CGPoint, radius: CGFloat, onto base: CIImage) -> CIImage {
    let side = image.extent.width
    let mask = CIFilter.radialGradient()
    mask.center = CGPoint(x: to.x * side, y: (1 - to.y) * side)
    mask.radius0 = Float(radius * 0.7 * side)
    mask.radius1 = Float(radius * side)
    mask.color0 = .white
    mask.color1 = .clear
    let blend = CIFilter.blendWithAlphaMask()
    blend.inputImage = image.transformed(
        by: .init(translationX: ((to.x - from.x) * side).rounded(), y: ((from.y - to.y) * side).rounded()))
    blend.backgroundImage = base
    blend.maskImage = mask.outputImage
    return (blend.outputImage ?? base).cropped(to: image.extent)
}

let moon = CGPoint(x: 0.552, y: 0.274)

/// Clean sky over the painted moon.
func withoutMoon(_ night: CIImage) -> CIImage {
    copyPatch(night, from: CGPoint(x: 0.199, y: 0.338), to: moon, radius: 0.052, onto: night)
}

/// The moon and its glow alone, with a soft edge on nothing.
func onlyMoon(_ night: CIImage) -> CIImage {
    let side = night.extent.width
    let radius: CGFloat = 0.046
    let box = CGRect(
        x: (moon.x - radius) * side, y: (1 - moon.y - radius) * side, width: 2 * radius * side,
        height: 2 * radius * side)
    return copyPatch(
        night, from: moon, to: moon, radius: radius, onto: CIImage(color: .clear).cropped(to: night.extent)
    )
    .cropped(to: box.integral)
}

func painting(_ name: String) -> CIImage {
    guard let image = CIImage(contentsOf: input.appendingPathComponent("\(name).png"), options: [.colorSpace: NSNull()])
    else { fatalError("\(name).png is missing") }
    return image
}

let night = painting("Night")
for (picture, asset, type) in [
    (painting("Day"), "scene_shore_day", "heic"), (withoutMoon(night), "scene_shore_night", "heic"),
    (onlyMoon(night), "scene_shore_moon", "png"),
] {
    let output = catalog.appendingPathComponent("\(asset).imageset/\(asset).\(type)")
    guard let sRGB = CGColorSpace(name: CGColorSpace.sRGB),
        let pixels = context.createCGImage(picture, from: picture.extent, format: .RGBA8, colorSpace: sRGB),
        let file = CGImageDestinationCreateWithURL(output as CFURL, "public.\(type)" as CFString, 1, nil)
    else { fatalError("\(asset) cannot be written") }
    CGImageDestinationAddImage(file, pixels, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
    guard CGImageDestinationFinalize(file) else { fatalError("\(asset) cannot be written") }
}
