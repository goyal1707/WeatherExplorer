//
//  SampleData.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

// MARK: - Default City

extension City {
    /// Default city shown on first launch, before the user searches for anything (Assumption: Manali).
    static let sample = City(id: 1, name: "Manali", region: "Himachal Pradesh",
                             country: "India", latitude: 32.2574, longitude: 77.17481)
}
