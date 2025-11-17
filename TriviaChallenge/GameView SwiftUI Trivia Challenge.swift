import SwiftUI
import Combine

struct GameView: View {
    let questions: [TriviaQuestion]
    let timerDuration: Int
    
    @State private var currentQuestionIndex = 0
    @State private var selectedAnswers: [UUID: String] = [:]
    @State private var showingScore = false
    @State private var showingResults = false
    @State private var score = 0
    @State private var timeRemaining = 0
    @State private var timerCancellable: AnyCancellable?
    @State private var gameSubmitted = false
    @State private var scrollToQuestion: UUID?
    
    @Environment(\.dismiss) var dismiss
    
    var currentQuestion: TriviaQuestion? {
        guard currentQuestionIndex < questions.count else { return nil }
        return questions[currentQuestionIndex]
    }
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                gradient: Gradient(colors: [
                    gameSubmitted && showingResults ? Color.green.opacity(0.3) : Color.green.opacity(0.2),
                    Color.white
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header with Timer and Back button
                HStack {
                    Button(action: {
                        dismiss()
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                        .foregroundColor(.blue)
                    }
                    
                    Spacer()
                    
                    if timerDuration > 0 && !gameSubmitted {
                        Text("Time remaining: \(formatTime(timeRemaining))")
                            .font(.headline)
                            .foregroundColor(timeRemaining < 10 ? .red : .black)
                    }
                }
                .padding()
                .background(Color.white.opacity(0.9))
                
                // Question Display
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 20) {
                            ForEach(Array(questions.enumerated()), id: \.element.id) { index, question in
                                QuestionCardView(
                                    question: question,
                                    questionNumber: index + 1,
                                    totalQuestions: questions.count,
                                    selectedAnswer: selectedAnswers[question.id],
                                    showingResults: showingResults && gameSubmitted,
                                    onAnswerSelected: { answer in
                                        if !gameSubmitted {
                                            selectedAnswers[question.id] = answer
                                        }
                                    }
                                )
                                .id(question.id)
                            }
                        }
                        .padding()
                    }
                    .onChange(of: scrollToQuestion) { oldValue, newValue in
                        if let questionId = newValue {
                            withAnimation {
                                proxy.scrollTo(questionId, anchor: .top)
                            }
                        }
                    }
                }
                
                // Submit Button
                if !gameSubmitted {
                    Button(action: submitAnswers) {
                        Text("Submit")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .cornerRadius(25)
                    }
                    .padding()
                    .background(Color.white.opacity(0.9))
                }
            }
        }
#if os(iOS)
        .navigationBarHidden(true)
#endif
        .onAppear {
            setupTimer()
        }
        .onDisappear {
            timerCancellable?.cancel()
        }
        .alert("Quiz Complete!", isPresented: $showingScore) {
            Button("View Results") {
                showingResults = true
            }
            Button("Back to Menu") {
                dismiss()
            }
        } message: {
            Text("You scored \(score)/\(questions.count)!")
        }
    }
    
    private func setupTimer() {
        guard timerDuration > 0 else { return }
        
        timeRemaining = timerDuration
        
        timerCancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { _ in
                if timeRemaining > 0 {
                    timeRemaining -= 1
                } else {
                    submitAnswers()
                }
            }
    }
    
    private func submitAnswers() {
        guard !gameSubmitted else { return }
        
        gameSubmitted = true
        timerCancellable?.cancel()
        
        // Calculate score
        score = 0
        for question in questions {
            if let selectedAnswer = selectedAnswers[question.id],
               selectedAnswer.htmlDecoded == question.correctAnswer.htmlDecoded {
                score += 1
            }
        }
        
        showingScore = true
    }
    
    private func formatTime(_ seconds: Int) -> String {
        if seconds >= 60 {
            let minutes = seconds / 60
            let remainingSeconds = seconds % 60
            return String(format: "%d:%02d", minutes, remainingSeconds)
        } else {
            return "\(seconds)s"
        }
    }
}

struct QuestionCardView: View {
    let question: TriviaQuestion
    let questionNumber: Int
    let totalQuestions: Int
    let selectedAnswer: String?
    let showingResults: Bool
    let onAnswerSelected: (String) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Question Header
            HStack {
                Text("Question \(questionNumber)/\(totalQuestions)")
                    .font(.caption)
                    .foregroundColor(.gray)
                Spacer()
                Text(question.category.htmlDecoded)
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            // Question Text
            Text(question.decodedQuestion)
                .font(.body)
                .fontWeight(.medium)
                .fixedSize(horizontal: false, vertical: true)
            
            Divider()
            
            // Answer Options
            VStack(spacing: 12) {
                if question.type == "boolean" {
                    // True/False Layout
                    ForEach(["True", "False"], id: \.self) { answer in
                        AnswerButton(
                            answer: answer,
                            prefix: answer == "True" ? "A." : "B.",
                            isSelected: selectedAnswer?.htmlDecoded == answer,
                            isCorrect: showingResults && answer == question.decodedCorrectAnswer,
                            isIncorrect: showingResults && selectedAnswer?.htmlDecoded == answer && answer != question.decodedCorrectAnswer,
                            showingResults: showingResults,
                            action: { onAnswerSelected(answer) }
                        )
                    }
                } else {
                    // Multiple Choice Layout
                    ForEach(Array(question.allAnswers.enumerated()), id: \.element) { index, answer in
                        AnswerButton(
                            answer: answer.htmlDecoded,
                            prefix: "\(Character(UnicodeScalar(65 + index)!)).",
                            isSelected: selectedAnswer?.htmlDecoded == answer.htmlDecoded,
                            isCorrect: showingResults && answer.htmlDecoded == question.decodedCorrectAnswer,
                            isIncorrect: showingResults && selectedAnswer?.htmlDecoded == answer.htmlDecoded && answer.htmlDecoded != question.decodedCorrectAnswer,
                            showingResults: showingResults,
                            action: { onAnswerSelected(answer) }
                        )
                    }
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
}

struct AnswerButton: View {
    let answer: String
    let prefix: String
    let isSelected: Bool
    let isCorrect: Bool
    let isIncorrect: Bool
    let showingResults: Bool
    let action: () -> Void
    
    var backgroundColor: Color {
        if showingResults {
            if isCorrect {
                return Color.green.opacity(0.3)
            } else if isIncorrect {
                return Color.red.opacity(0.3)
            }
        }
        return isSelected ? Color.blue.opacity(0.1) : Color.gray.opacity(0.05)
    }
    
    var borderColor: Color {
        if showingResults {
            if isCorrect {
                return Color.green
            } else if isIncorrect {
                return Color.red
            }
        }
        return isSelected ? Color.blue : Color.gray.opacity(0.3)
    }
    
    var body: some View {
        Button(action: action) {
            HStack {
                Text(prefix)
                    .fontWeight(.bold)
                    .frame(width: 30, alignment: .leading)
                
                Text(answer)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                
                Spacer()
                
                if isSelected && !showingResults {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.blue)
                } else if showingResults {
                    if isCorrect {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    } else if isIncorrect {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.red)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(backgroundColor)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(borderColor, lineWidth: isSelected || showingResults ? 2 : 1)
            )
        }
        .disabled(showingResults)
    }
}

#Preview {
    GameView(
        questions: [
            TriviaQuestion(
                category: "General Knowledge",
                type: "multiple",
                difficulty: "easy",
                question: "What is the capital of France?",
                correctAnswer: "Paris",
                incorrectAnswers: ["London", "Berlin", "Madrid"]
            )
        ],
        timerDuration: 60
    )
}
