import Foundation
import Combine

class NetworkManager: ObservableObject {
    static let shared = NetworkManager()
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private var cancellables = Set<AnyCancellable>()
    
    func fetchTriviaQuestions(
        amount: Int,
        category: TriviaCategory,
        difficulty: TriviaDifficulty,
        type: TriviaType,
        completion: @escaping (Result<[TriviaQuestion], Error>) -> Void
    ) {
        // Build URL with query parameters
        var components = URLComponents(string: "https://opentdb.com/api.php")!
        var queryItems = [URLQueryItem(name: "amount", value: String(amount))]
        
        if category != .any {
            queryItems.append(URLQueryItem(name: "category", value: category.rawValue))
        }
        
        if difficulty != .any {
            queryItems.append(URLQueryItem(name: "difficulty", value: difficulty.rawValue))
        }
        
        if type != .any {
            queryItems.append(URLQueryItem(name: "type", value: type.rawValue))
        }
        
        components.queryItems = queryItems
        
        guard let url = components.url else {
            completion(.failure(NetworkError.invalidURL))
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        URLSession.shared.dataTaskPublisher(for: url)
            .map(\.data)
            .decode(type: TriviaResponse.self, decoder: JSONDecoder())
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] result in
                    self?.isLoading = false
                    switch result {
                    case .failure(let error):
                        self?.errorMessage = error.localizedDescription
                        completion(.failure(error))
                    case .finished:
                        break
                    }
                },
                receiveValue: { [weak self] response in
                    switch response.responseCode {
                    case 0:
                        completion(.success(response.results))
                    case 1:
                        self?.errorMessage = "No Results: The API doesn't have enough questions for your query."
                        completion(.failure(NetworkError.noResults))
                    case 2:
                        self?.errorMessage = "Invalid Parameter: Contains an invalid parameter."
                        completion(.failure(NetworkError.invalidParameter))
                    case 3:
                        self?.errorMessage = "Token Not Found: Session token does not exist."
                        completion(.failure(NetworkError.tokenNotFound))
                    case 4:
                        self?.errorMessage = "Token Empty: Session token has returned all possible questions."
                        completion(.failure(NetworkError.tokenEmpty))
                    case 5:
                        self?.errorMessage = "Rate Limit: Too many requests. Please wait before trying again."
                        completion(.failure(NetworkError.rateLimit))
                    default:
                        self?.errorMessage = "Unknown error occurred."
                        completion(.failure(NetworkError.unknown))
                    }
                }
            )
            .store(in: &cancellables)
    }
}

// Network Errors
enum NetworkError: LocalizedError {
    case invalidURL
    case noResults
    case invalidParameter
    case tokenNotFound
    case tokenEmpty
    case rateLimit
    case unknown
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .noResults:
            return "No Results: The API doesn't have enough questions for your query."
        case .invalidParameter:
            return "Invalid Parameter"
        case .tokenNotFound:
            return "Token Not Found"
        case .tokenEmpty:
            return "Token Empty"
        case .rateLimit:
            return "Rate Limit Exceeded"
        case .unknown:
            return "Unknown Error"
        }
    }
}
