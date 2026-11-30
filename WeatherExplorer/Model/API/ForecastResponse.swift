//
//  ForecastResponse.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

/// Raw response of the Open-Meteo forecast API.
/// Each `CodingKeys` enum maps the API's JSON names (e.g. `temperature_2m`) to cleaner property names.
struct ForecastResponse: Decodable {
    let latitude: Double
    let longitude: Double
    let elevation: Double?
    let current: Current
    let daily: Daily
    let hourly: Hourly?

    /// Hourly data: 7 days x 24 = 168 values. Only snow depth is requested.
    struct Hourly: Decodable {
        let time: [String]          // "2026-11-27T13:00", in the city's local time
        let snowDepth: [Double?]    // In meters (not cm); can be null

        enum CodingKeys: String, CodingKey {
            case time
            case snowDepth = "snow_depth"
        }
    }

    struct Current: Decodable {
        let temperature: Double
        let apparentTemperature: Double
        let relativeHumidity: Double
        let isDay: Int                 // 1 = day, 0 = night
        let precipitation: Double
        let rain: Double
        let snowfall: Double
        let weatherCode: Int           // WMO code (0 = clear, 71 = snow, ...)
        let windSpeed: Double

        enum CodingKeys: String, CodingKey {
            case temperature = "temperature_2m"
            case apparentTemperature = "apparent_temperature"
            case relativeHumidity = "relative_humidity_2m"
            case isDay = "is_day"
            case precipitation, rain, snowfall
            case weatherCode = "weather_code"
            case windSpeed = "wind_speed_10m"
        }
    }

    /// Daily data is column-oriented: every property is an array with one value per day.
    /// Index 0 is today.
    struct Daily: Decodable {
        let time: [String]                          // "2026-11-27"
        let weatherCode: [Int]
        let temperatureMax: [Double]
        let temperatureMin: [Double]
        // The API may return null for the arrays below, hence [Double?]
        let precipitationProbabilityMax: [Double?]
        let precipitationSum: [Double?]
        let snowfallSum: [Double?]
        let windSpeedMax: [Double?]
        let sunrise: [String]
        let sunset: [String]

        enum CodingKeys: String, CodingKey {
            case time
            case weatherCode = "weather_code"
            case temperatureMax = "temperature_2m_max"
            case temperatureMin = "temperature_2m_min"
            case precipitationProbabilityMax = "precipitation_probability_max"
            case precipitationSum = "precipitation_sum"
            case snowfallSum = "snowfall_sum"
            case windSpeedMax = "wind_speed_10m_max"
            case sunrise, sunset
        }
    }
}
