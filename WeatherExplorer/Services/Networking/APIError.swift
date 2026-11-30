//
//  APIError.swift
//  WeatherExplorer
//
//  Created by Saurabh Goyal on 27/11/26.
//

import Foundation

/// All network-layer errors in one place.
enum APIError: LocalizedError {
    case invalidURL
    case badStatus(Int)        // Non-2xx HTTP status, e.g. 404, 500
    case decoding(Error)       // JSON did not match the expected shape
    case network(Error)        // No connection, timeout, etc.
    case invalidData

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid request URL."
        case .badStatus(let code): return "Server error (\(code)). Please try again."
        case .decoding: return "Could not read the server response."
        case .network: return "Network problem. Check your internet connection."
        case .invalidData: return "Unexpected data from the server."
        }
    }
}
