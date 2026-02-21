import Foundation

struct AppConfig {
    let supabaseURL: URL
    let supabaseAnonKey: String

    static func load() throws -> AppConfig {
        guard
            let info = Bundle.main.infoDictionary,
            let urlString = info["SUPABASE_URL"] as? String,
            let key = info["SUPABASE_ANON_KEY"] as? String,
            !urlString.isEmpty,
            !key.isEmpty,
            let url = URL(string: urlString)
        else {
            throw AppError.configuration(
                "Missing SUPABASE_URL or SUPABASE_ANON_KEY. Set them in Secrets.xcconfig."
            )
        }

        return AppConfig(supabaseURL: url, supabaseAnonKey: key)
    }
}
