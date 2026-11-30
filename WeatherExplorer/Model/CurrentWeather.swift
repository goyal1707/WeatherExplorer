//
//  CurrentWeather.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

struct CurrentWeather {
    let temperature: Double
    let feelsLike: Double
    let high: Double
    let low: Double
    let condition: WeatherCondition
    var isDay: Bool = true
}
