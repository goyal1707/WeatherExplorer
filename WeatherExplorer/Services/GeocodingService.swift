//
//  GeocodingService.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

protocol GeocodingServiceProtocol {
    func searchCities(matching query: String) async throws -> [City]
}

struct GeocodingService: GeocodingServiceProtocol {
    private let client: APIClientProtocol

    init(client: APIClientProtocol = APIClient()) {
        self.client = client
    }

    func searchCities(matching query: String) async throws -> [City] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        // Open-Meteo requires at least 2 characters; skip the network call otherwise
        guard trimmed.count >= 2 else { return [] }

        guard let url = OpenMeteoEndpoint.geocoding(query: trimmed) else {
            throw APIError.invalidURL
        }
        let response = try await client.get(GeocodingResponse.self, from: url)
        // The API omits `results` entirely when nothing matches, so treat nil as an empty list
        return (response.results ?? []).map(City.init(from:))
    }
}
