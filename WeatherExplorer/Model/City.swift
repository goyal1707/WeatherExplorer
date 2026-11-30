//
//  City.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

struct City: Identifiable, Hashable {
    let id: Int
    let name: String
    let region: String
    let country: String
    let latitude: Double
    let longitude: Double
    var elevation: Double? = nil

    var subtitle: String {
        [region, country].filter { !$0.isEmpty }.joined(separator: ", ")
    }
}
