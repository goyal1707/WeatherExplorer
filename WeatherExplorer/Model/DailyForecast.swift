//
//  DailyForecast.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

/// Forecast for a single day of the 7-day window.
/// The scoring engine (Step 4) consumes all of these values.
struct DailyForecast: Identifiable {
    let date: Date
    let tempMax: Double
    let tempMin: Double
    let condition: WeatherCondition
    let precipitationProbability: Double
    let precipitationSum: Double
    let snowfallSum: Double
    let windSpeedMax: Double
    var snowDepthMax: Double? = nil
    var id: Date { date } 
}
