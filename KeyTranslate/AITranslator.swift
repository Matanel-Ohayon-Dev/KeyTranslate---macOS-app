import Foundation

// MARK: - AI Translator

class AITranslator {
    static let shared = AITranslator()
    
    private let apiEndpoint = "https://api.anthropic.com/v1/messages"
    private var apiKey: String?
    
    private init() {
        loadAPIKey()
    }
    
    // MARK: - API Key Management
    
    func loadAPIKey() {
        apiKey = UserDefaults.standard.string(forKey: "anthropicAPIKey")
    }
    
    func setAPIKey(_ key: String) {
        apiKey = key
        UserDefaults.standard.set(key, forKey: "anthropicAPIKey")
    }
    
    func hasAPIKey() -> Bool {
        return apiKey != nil && !(apiKey?.isEmpty ?? true)
    }
    
    func clearAPIKey() {
        apiKey = nil
        UserDefaults.standard.removeObject(forKey: "anthropicAPIKey")
    }
    
    // MARK: - Translation
    
    func translate(text: String, targetLanguage: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let apiKey = apiKey, !apiKey.isEmpty else {
            completion(.failure(AITranslatorError.noAPIKey))
            return
        }
        
        guard let url = URL(string: apiEndpoint) else {
            completion(.failure(AITranslatorError.invalidURL))
            return
        }
        
        // Build the prompt
        let prompt = buildTranslationPrompt(text: text, targetLanguage: targetLanguage)
        
        // Build request body
        let requestBody: [String: Any] = [
            "model": "claude-sonnet-4-20250514",
            "max_tokens": 2048,
            "messages": [
                [
                    "role": "user",
                    "content": prompt
                ]
            ]
        ]
        
        guard let jsonData = try? JSONSerialization.data(withJSONObject: requestBody) else {
            completion(.failure(AITranslatorError.encodingFailed))
            return
        }
        
        // Create request
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.httpBody = jsonData
        
        // Make request
        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(AITranslatorError.noData))
                return
            }
            
            // Parse response
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    // Check for API errors
                    if let errorInfo = json["error"] as? [String: Any],
                       let errorMessage = errorInfo["message"] as? String {
                        completion(.failure(AITranslatorError.apiError(errorMessage)))
                        return
                    }
                    
                    // Extract translated text
                    if let content = json["content"] as? [[String: Any]],
                       let firstBlock = content.first,
                       let translatedText = firstBlock["text"] as? String {
                        completion(.success(translatedText))
                        return
                    }
                }
                completion(.failure(AITranslatorError.parseError))
            } catch {
                completion(.failure(error))
            }
        }
        
        task.resume()
    }
    
    // MARK: - Smart Translation (Auto-detect)
    
    func translateSmart(text: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let apiKey = apiKey, !apiKey.isEmpty else {
            completion(.failure(AITranslatorError.noAPIKey))
            return
        }
        
        guard let url = URL(string: apiEndpoint) else {
            completion(.failure(AITranslatorError.invalidURL))
            return
        }
        
        // Auto-detect and translate prompt
        let prompt = """
        Translate the following text intelligently:
        
        1. Detect the source language
        2. Translate to the most appropriate target language:
           - If it's in English, translate to Hebrew
           - If it's in Hebrew, translate to English
           - If it's in another language, translate to English
        3. Return ONLY the translated text, nothing else. No explanations, no "Here is the translation:", just the pure translated text.
        
        Text to translate:
        \(text)
        """
        
        let requestBody: [String: Any] = [
            "model": "claude-sonnet-4-20250514",
            "max_tokens": 2048,
            "messages": [
                [
                    "role": "user",
                    "content": prompt
                ]
            ]
        ]
        
        guard let jsonData = try? JSONSerialization.data(withJSONObject: requestBody) else {
            completion(.failure(AITranslatorError.encodingFailed))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.httpBody = jsonData
        
        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                completion(.failure(AITranslatorError.noData))
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    if let errorInfo = json["error"] as? [String: Any],
                       let errorMessage = errorInfo["message"] as? String {
                        completion(.failure(AITranslatorError.apiError(errorMessage)))
                        return
                    }
                    
                    if let content = json["content"] as? [[String: Any]],
                       let firstBlock = content.first,
                       let translatedText = firstBlock["text"] as? String {
                        completion(.success(translatedText.trimmingCharacters(in: .whitespacesAndNewlines)))
                        return
                    }
                }
                completion(.failure(AITranslatorError.parseError))
            } catch {
                completion(.failure(error))
            }
        }
        
        task.resume()
    }
    
    // MARK: - Helper
    
    private func buildTranslationPrompt(text: String, targetLanguage: String) -> String {
        return """
        Translate the following text to \(targetLanguage).
        Return ONLY the translated text with no explanations or additional context.
        
        Text to translate:
        \(text)
        """
    }
}

// MARK: - Errors

enum AITranslatorError: LocalizedError {
    case noAPIKey
    case invalidURL
    case noData
    case encodingFailed
    case parseError
    case apiError(String)
    
    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "No API key configured. Please add your Anthropic API key in settings."
        case .invalidURL:
            return "Invalid API endpoint URL"
        case .noData:
            return "No data received from API"
        case .encodingFailed:
            return "Failed to encode request"
        case .parseError:
            return "Failed to parse API response"
        case .apiError(let message):
            return "API Error: \(message)"
        }
    }
}
