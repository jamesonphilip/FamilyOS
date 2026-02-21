import Foundation

protocol SessionStoring {
    func save(_ session: AppSession) throws
    func load() throws -> AppSession?
    func clear() throws
}

final class SessionStore: SessionStoring {
    private let keychain: KeychainStoring
    private let key = "supabase_session"

    init(keychain: KeychainStoring) {
        self.keychain = keychain
    }

    func save(_ session: AppSession) throws {
        let data = try JSONCoding.encoder.encode(session)
        try keychain.set(data, for: key)
    }

    func load() throws -> AppSession? {
        guard let data = try keychain.get(key) else {
            return nil
        }
        return try JSONCoding.decoder.decode(AppSession.self, from: data)
    }

    func clear() throws {
        try keychain.remove(key)
    }
}
