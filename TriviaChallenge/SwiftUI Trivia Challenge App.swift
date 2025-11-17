import Foundation

// API Response Model
struct TriviaResponse: Codable {
    let responseCode: Int
    let results: [TriviaQuestion]
    
    enum CodingKeys: String, CodingKey {
        case responseCode = "response_code"
        case results
    }
}

// Question Model
struct TriviaQuestion: Codable, Identifiable {
    let id = UUID()
    let category: String
    let type: String
    let difficulty: String
    let question: String
    let correctAnswer: String
    let incorrectAnswers: [String]
    let allAnswers: [String]
    
    enum CodingKeys: String, CodingKey {
        case category
        case type
        case difficulty
        case question
        case correctAnswer = "correct_answer"
        case incorrectAnswers = "incorrect_answers"
    }
    
    // Initialize from decoder and shuffle answers once
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        category = try container.decode(String.self, forKey: .category)
        type = try container.decode(String.self, forKey: .type)
        difficulty = try container.decode(String.self, forKey: .difficulty)
        question = try container.decode(String.self, forKey: .question)
        correctAnswer = try container.decode(String.self, forKey: .correctAnswer)
        incorrectAnswers = try container.decode([String].self, forKey: .incorrectAnswers)
        
        // Shuffle answers once during initialization
        allAnswers = (incorrectAnswers + [correctAnswer]).shuffled()
    }
    
    // Manual initializer for preview/testing
    init(category: String, type: String, difficulty: String, question: String, correctAnswer: String, incorrectAnswers: [String]) {
        self.category = category
        self.type = type
        self.difficulty = difficulty
        self.question = question
        self.correctAnswer = correctAnswer
        self.incorrectAnswers = incorrectAnswers
        self.allAnswers = (incorrectAnswers + [correctAnswer]).shuffled()
    }
    
    // Decode HTML entities in question text
    var decodedQuestion: String {
        question.htmlDecoded
    }
    
    var decodedCorrectAnswer: String {
        correctAnswer.htmlDecoded
    }
}

// Answer Tracking
struct AnswerSelection: Identifiable {
    let id = UUID()
    let questionId: UUID
    var selectedAnswer: String?
    let correctAnswer: String
    
    var isCorrect: Bool {
        selectedAnswer?.htmlDecoded == correctAnswer.htmlDecoded
    }
}

// HTML Decoding Extension
extension String {
    var htmlDecoded: String {
        let entities = [
            "&quot;": "\"",
            "&amp;": "&",
            "&lt;": "<",
            "&gt;": ">",
            "&#039;": "'",
            "&apos;": "'",
            "&ndash;": "–",
            "&mdash;": "—",
            "&rsquo;": "'",
            "&lsquo;": "'",
            "&rdquo;": """
            ,
            "&ldquo;":
 """,
            "&nbsp;": " ",
            "&eacute;": "é",
            "&oacute;": "ó",
            "&uuml;": "ü"
        ]
        
        var result = self
        for (entity, character) in entities {
            result = result.replacingOccurrences(of: entity, with: character)
        }
        return result
    }
}

// Category Enum
enum TriviaCategory: String, CaseIterable {
    case any = ""
    case generalKnowledge = "9"
    case entertainment = "11"
    case music = "12"
    case television = "14"
    case videoGames = "15"
    case boardGames = "16"
    case science = "17"
    case computers = "18"
    case mathematics = "19"
    case mythology = "20"
    case sports = "21"
    case geography = "22"
    case history = "23"
    case politics = "24"
    case art = "25"
    case celebrities = "26"
    case animals = "27"
    case vehicles = "28"
    case comics = "29"
    case gadgets = "30"
    
    var displayName: String {
        switch self {
        case .any: return "Any Category"
        case .generalKnowledge: return "General Knowledge"
        case .entertainment: return "Entertainment: Film"
        case .music: return "Entertainment: Music"
        case .television: return "Entertainment: Television"
        case .videoGames: return "Entertainment: Video Games"
        case .boardGames: return "Entertainment: Board Games"
        case .science: return "Science & Nature"
        case .computers: return "Science: Computers"
        case .mathematics: return "Science: Mathematics"
        case .mythology: return "Mythology"
        case .sports: return "Sports"
        case .geography: return "Geography"
        case .history: return "History"
        case .politics: return "Politics"
        case .art: return "Art"
        case .celebrities: return "Celebrities"
        case .animals: return "Animals"
        case .vehicles: return "Vehicles"
        case .comics: return "Entertainment: Comics"
        case .gadgets: return "Science: Gadgets"
        }
    }
}

// Difficulty Enum
enum TriviaDifficulty: String, CaseIterable {
    case any = ""
    case easy = "easy"
    case medium = "medium"
    case hard = "hard"
    
    var displayName: String {
        switch self {
        case .any: return "Any"
        case .easy: return "Easy"
        case .medium: return "Medium"
        case .hard: return "Hard"
        }
    }
}

// Question Type Enum
enum TriviaType: String, CaseIterable {
    case any = ""
    case multiple = "multiple"
    case boolean = "boolean"
    
    var displayName: String {
        switch self {
        case .any: return "Any Type"
        case .multiple: return "Multiple Choice"
        case .boolean: return "True or False"
        }
    }
}
