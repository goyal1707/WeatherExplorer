//
//  ActivityScore+Display.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

extension ActivityScore {
    /// Formatted score for display. Whole numbers drop the decimal: 9 -> "9 / 10", 0 -> "0 / 10".
    /// Fractional values keep one decimal: 9.2 -> "9.2 / 10". A nil score returns "N/A".
    /// Kept in a separate extension so it can be unit tested in isolation.
    var scoreText: String {
        guard let score else { return "N/A" }
        let rounded = (score * 10).rounded() / 10     // Round to 1 decimal first, so 9.96 becomes 10 and prints as "10", not "10.0"
        let number = rounded == rounded.rounded()
            ? String(Int(rounded))
            : String(format: "%.1f", rounded)
        return "\(number) / 10"
    }
}
