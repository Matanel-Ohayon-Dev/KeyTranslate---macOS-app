import Foundation

// MARK: - Local AI Translator (connects to Python server)

class LocalAITranslator {
    static let shared = LocalAITranslator()
    
    private let serverURL = "http://127.0.0.1:5000"
    private var isServerAvailable = false
    
    private init() {
        checkServerHealth()
    }
    
    // MARK: - Server Health Check
    
    func checkServerHealth(completion: ((Bool) -> Void)? = nil) {
        guard let url = URL(string: "\(serverURL)/health") else {
            completion?(false)
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 2.0
        
        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            let available = error == nil && data != nil
            self?.isServerAvailable = available
            completion?(available)
        }
        task.resume()
    }
    
    func isAvailable() -> Bool {
        return isServerAvailable
    }
    
    // MARK: - Translation
    
    func translate(text: String, sourceLang: String? = nil, targetLang: String? = nil, completion: @escaping (Result<String, Error>) -> Void) {
        guard let url = URL(string: "\(serverURL)/translate") else {
            completion(.failure(LocalAIError.invalidURL))
            return
        }
        
        // Build request body
        var requestBody: [String: Any] = ["text": text]
        if let source = sourceLang {
            requestBody["source_lang"] = source
        }
        if let target = targetLang {
            requestBody["target_lang"] = target
        }
        
        guard let jsonData = try? JSONSerialization.data(withJSONObject: requestBody) else {
            completion(.failure(LocalAIError.encodingFailed))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = jsonData
        request.timeoutInterval = 30.0
        
        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(LocalAIError.noData))
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    // Check for errors
                    if let errorMsg = json["error"] as? String {
                        completion(.failure(LocalAIError.serverError(errorMsg)))
                        return
                    }
                    
                    // Extract translated text
                    if let translated = json["translated_text"] as? String {
                        completion(.success(translated))
                        return
                    }
                }
                completion(.failure(LocalAIError.parseError))
            } catch {
                completion(.failure(error))
            }
        }
        task.resume()
    }
    
    // MARK: - Smart Translation (auto-detect)
    
    func translateSmart(text: String, completion: @escaping (Result<String, Error>) -> Void) {
        // Let the server auto-detect language and choose target
        translate(text: text, sourceLang: nil, targetLang: nil, completion: completion)
    }
    
    // MARK: - Preload Models
    
    func preloadModels(_ models: [String], completion: ((Bool) -> Void)? = nil) {
        guard let url = URL(string: "\(serverURL)/preload") else {
            completion?(false)
            return
        }
        
        let requestBody: [String: Any] = ["models": models]
        guard let jsonData = try? JSONSerialization.data(withJSONObject: requestBody) else {
            completion?(false)
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = jsonData
        
        let task = URLSession.shared.dataTask(with: request) { data, _, error in
            completion?(error == nil && data != nil)
        }
        task.resume()
    }
}

// MARK: - Errors

enum LocalAIError: LocalizedError {
    case invalidURL
    case noData
    case encodingFailed
    case parseError
    case serverError(String)
    case serverNotAvailable
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid server URL"
        case .noData:
            return "No data received from server"
        case .encodingFailed:
            return "Failed to encode request"
        case .parseError:
            return "Failed to parse server response"
        case .serverError(let message):
            return "Server error: \(message)"
        case .serverNotAvailable:
            return "Local AI server is not available. Please start the server first."
        }
    }
}
