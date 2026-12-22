import Foundation

struct ApiError: Error {
    var code: String
    var details: JSONValue?
    var message: String { Copy.errorMessage(code) }
}

enum ApiClient {
    static var baseURL = URL(string: ProcessInfo.processInfo.environment["CARBADAPT_API_URL"] ?? "http://127.0.0.1:4050")!

    static func send<T: Decodable>(
        _ path: String,
        method: String = "GET",
        token: String? = nil,
        body: Encodable? = nil
    ) async throws -> T {
        guard let url = URL(string: path, relativeTo: baseURL) else {
            throw ApiError(code: "internal_error")
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(AnyEncodable(body))
        }
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw ApiError(code: "internal_error")
        }
        let payload: Any
        do {
            payload = try JSONSerialization.jsonObject(with: data)
        } catch {
            throw ApiError(code: "invalid_json")
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 500
        if status >= 400 {
            if let body = try? JSONDecoder().decode(HttpErrorBody.self, from: data) {
                throw ApiError(code: body.error, details: body.details)
            }
            throw ApiError(code: "internal_error")
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            _ = payload
            throw ApiError(code: "internal_error")
        }
    }
}

private struct AnyEncodable: Encodable {
    private let encodeFunc: (Encoder) throws -> Void
    init(_ value: Encodable) {
        encodeFunc = value.encode
    }
    func encode(to encoder: Encoder) throws {
        try encodeFunc(encoder)
    }
}

struct LoginBody: Encodable {
    var athleteId: String
}
