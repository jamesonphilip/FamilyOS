import XCTest
@testable import FamilyOS

final class ImageCacheTests: XCTestCase {

    private var cache: ImageCache!
    private var cacheDir: URL!

    override func setUp() {
        super.setUp()
        // Use a unique temp directory per test so tests are isolated
        cacheDir = FileManager.default
            .temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
        cache = ImageCache(maxDiskMB: 1)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: cacheDir)
        super.tearDown()
    }

    func testMemoryCacheRoundTrip() {
        let url = URL(string: "familyos://test/memory")!
        let image = makeTestImage()

        XCTAssertNil(cache.image(for: url))
        cache.setImage(image, for: url)
        XCTAssertNotNil(cache.image(for: url))
    }

    func testDiskCacheRoundTrip() throws {
        let url = URL(string: "familyos://test/disk")!
        let image = makeTestImage()

        cache.setImage(image, for: url)

        // Simulate a fresh cache (empty memory, but disk still present)
        let freshCache = ImageCache(maxDiskMB: 1)
        // Allow the disk write to complete
        Thread.sleep(forTimeInterval: 0.2)
        XCTAssertNotNil(freshCache.image(for: url), "Image should be read from disk")
    }

    func testCacheMissReturnsNil() {
        let url = URL(string: "familyos://test/miss")!
        XCTAssertNil(cache.image(for: url))
    }

    // MARK: - Helpers

    private func makeTestImage() -> UIImage {
        let size = CGSize(width: 10, height: 10)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            UIColor.red.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
    }
}
