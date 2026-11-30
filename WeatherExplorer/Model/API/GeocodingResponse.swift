//
//  GeocodingResponse.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

struct GeocodingResponse: Decodable {
    let results: [GeocodingResult]?
}


struct GeocodingResult: Decodable {
    let id: Int
    let name: String
    let latitude: Double
    let longitude: Double
    let elevation: Double?
    let country: String?
    let admin1: String?
}


extension City {
    init(from result: GeocodingResult) {
        self.init(id: result.id,
                  name: result.name,
                  region: result.admin1 ?? "",
                  country: result.country ?? "",
                  latitude: result.latitude,
                  longitude: result.longitude,
                  elevation: result.elevation)
    }
}
