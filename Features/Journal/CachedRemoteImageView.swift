import SwiftUI

private final class RemoteImageLoader: ObservableObject {
    @Published var image: UIImage?

    func load(path: String, service: JournalServicing) async {
        do {
            image = try await service.downloadImage(from: path)
        } catch {
            image = nil
        }
    }
}

struct CachedRemoteImageView: View {
    let path: String
    let service: JournalServicing

    @StateObject private var loader = RemoteImageLoader()

    var body: some View {
        Group {
            if let image = loader.image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Rectangle()
                    .fill(.quaternary)
                    .overlay {
                        Image(systemName: "photo")
                            .foregroundStyle(.secondary)
                    }
            }
        }
        .task(id: path) {
            await loader.load(path: path, service: service)
        }
    }
}
