import Foundation
import UIKit

protocol ImageCaching {
    func image(for url: URL) -> UIImage?
    func setImage(_ image: UIImage, for url: URL)
}

final class ImageCache: ImageCaching {
    private let cache = NSCache<NSURL, UIImage>()

    func image(for url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }

    func setImage(_ image: UIImage, for url: URL) {
        cache.setObject(image, forKey: url as NSURL)
    }
}
