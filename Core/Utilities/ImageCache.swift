import Foundation
import UIKit

protocol ImageCaching {
    func image(for url: URL) -> UIImage?
    func setImage(_ image: UIImage, for url: URL)
}

/// Two-tier cache: memory (NSCache) backed by disk (FileManager).
/// Images survive app restarts; the disk store is capped at ~100 MB and
/// uses LRU eviction via access-date tracking on the file system.
final class ImageCache: ImageCaching {
    private let memory = NSCache<NSURL, UIImage>()
    private let diskQueue = DispatchQueue(label: "familyos.imagecache.disk", qos: .utility)
    private let cacheDirectory: URL
    private let maxDiskBytes: Int

    init(maxDiskMB: Int = 100) {
        self.maxDiskBytes = maxDiskMB * 1024 * 1024
        let base = FileManager.default
            .urls(for: .cachesDirectory, in: .userDomainMask)
            .first!
        cacheDirectory = base.appendingPathComponent("FamilyOSImageCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)

        memory.totalCostLimit = 30 * 1024 * 1024 // 30 MB in-memory cap
    }

    func image(for url: URL) -> UIImage? {
        if let hit = memory.object(forKey: url as NSURL) { return hit }

        let diskURL = diskPath(for: url)
        guard let data = try? Data(contentsOf: diskURL),
              let image = UIImage(data: data) else { return nil }

        // Touch access date for LRU tracking (best-effort)
        diskQueue.async {
            try? FileManager.default.setAttributes(
                [.modificationDate: Date()],
                ofItemAtPath: diskURL.path
            )
        }

        memory.setObject(image, forKey: url as NSURL, cost: data.count)
        return image
    }

    func setImage(_ image: UIImage, for url: URL) {
        guard let data = image.jpegData(compressionQuality: 0.85) else { return }
        memory.setObject(image, forKey: url as NSURL, cost: data.count)
        let diskURL = diskPath(for: url)
        diskQueue.async { [weak self] in
            try? data.write(to: diskURL, options: .atomic)
            self?.evictIfNeeded()
        }
    }

    // MARK: - Private

    private func diskPath(for url: URL) -> URL {
        // Use a safe filename derived from the URL string
        let name = url.absoluteString
            .data(using: .utf8)
            .map { Data($0).base64EncodedString() }?
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
            ?? url.lastPathComponent
        return cacheDirectory.appendingPathComponent(name)
    }

    private func evictIfNeeded() {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: cacheDirectory,
            includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey]
        ) else { return }

        var total = 0
        var entries: [(url: URL, size: Int, date: Date)] = files.compactMap { url in
            guard let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey]),
                  let size = values.fileSize,
                  let date = values.contentModificationDate else { return nil }
            total += size
            return (url, size, date)
        }

        guard total > maxDiskBytes else { return }

        // Evict oldest files first
        entries.sort { $0.date < $1.date }
        for entry in entries {
            guard total > maxDiskBytes else { break }
            try? FileManager.default.removeItem(at: entry.url)
            total -= entry.size
        }
    }
}
