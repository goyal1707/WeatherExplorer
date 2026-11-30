//
//  APIClient.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

/// Contract for fetching and decoding data over HTTP.
/// The app uses the URLSession-backed `APIClient`; tests inject a mock, so no real network is needed.
protocol APIClientProtocol {
    func get<T: Decodable>(_ type: T.Type, from url: URL) async throws -> T
}

struct APIClient: APIClientProtocol {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func get<T: Decodable>(_ type: T.Type, from url: URL) async throws -> T {
        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(from: url)
        } catch let error as URLError where error.code == .cancelled {
            // Search-as-you-type cancels in-flight requests. Rethrow as CancellationError
            // so callers can ignore it instead of showing an error.
            throw CancellationError()
        } catch {
            throw APIError.network(error)
        }

        // A missing HTTPURLResponse is reported with status -1
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            throw APIError.badStatus((response as? HTTPURLResponse)?.statusCode ?? -1)
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.decoding(error)
        }
    }
}
