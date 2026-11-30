//
//  WeatherForecast.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

/// App-level result of one forecast request: current conditions plus the daily forecast.
/// `elevation` is optional and is used as a fallback when the selected city has no elevation from geocoding.
struct WeatherForecast {
    let current: CurrentWeather
    let daily: [DailyForecast]
    let elevation: Double?
}
