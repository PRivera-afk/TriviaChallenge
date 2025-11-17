import SwiftUI

struct OptionsView: View {
    @StateObject private var networkManager = NetworkManager.shared
    
    @State private var numberOfQuestions: Double = 10
    @State private var selectedCategory: TriviaCategory = .any
    @State private var selectedDifficulty: TriviaDifficulty = .any
    @State private var selectedType: TriviaType = .any
    @State private var timerDuration: Int = 60
    @State private var showingGameView = false
    @State private var questions: [TriviaQuestion] = []
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var showCategoryPicker = false
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                gradient: Gradient(colors: [Color.blue, Color.cyan]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                Text("Trivia Game")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.top, 20)
                    .padding(.bottom, 20)
                
                // Main content area
                VStack(spacing: 20) {
                    // Number of Questions
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(Int(numberOfQuestions))")
                            .font(.system(size: 48, weight: .bold))
                            .foregroundColor(.black)
                        
                        Slider(value: $numberOfQuestions, in: 5...50, step: 5)
                            .accentColor(.blue)
                    }
                    .padding(.horizontal, 30)
                    .padding(.top, 30)
                    
                    // Category Selection
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Select Category")
                            .font(.headline)
                            .foregroundColor(.black)
                        
                        Button(action: { showCategoryPicker = true }) {
                            HStack {
                                Text(selectedCategory.displayName)
                                    .foregroundColor(.gray)
                                Spacer()
                                Image(systemName: "chevron.down")
                                    .foregroundColor(.gray)
                            }
                            .padding()
                            .background(Color.white.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                        }
                    }
                    .padding(.horizontal, 30)
                    
                    // Difficulty Selection
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Difficulty:")
                                .font(.headline)
                                .foregroundColor(.black)
                            
                            Text(selectedDifficulty.displayName)
                                .font(.headline)
                                .foregroundColor(.black)
                            
                            Spacer()
                            
                            // Difficulty Slider/Toggle
                            HStack(spacing: 0) {
                                ForEach([TriviaDifficulty.easy, .medium, .hard], id: \.self) { difficulty in
                                    Rectangle()
                                        .fill(selectedDifficulty == difficulty ? Color.blue : Color.gray.opacity(0.3))
                                        .frame(height: 4)
                                        .onTapGesture {
                                            selectedDifficulty = difficulty
                                        }
                                }
                            }
                            .frame(width: 120)
                        }
                    }
                    .padding(.horizontal, 30)
                    
                    // Type Selection
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Select Type")
                            .font(.headline)
                            .foregroundColor(.black)
                        
                        Menu {
                            ForEach(TriviaType.allCases, id: \.self) { type in
                                Button(type.displayName) {
                                    selectedType = type
                                }
                            }
                        } label: {
                            HStack {
                                Text(selectedType.displayName)
                                    .foregroundColor(.gray)
                                Spacer()
                                Image(systemName: "chevron.down")
                                    .foregroundColor(.gray)
                            }
                            .padding()
                            .background(Color.white.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                        }
                    }
                    .padding(.horizontal, 30)
                    
                    // Timer Duration
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Timer Duration")
                            .font(.headline)
                            .foregroundColor(.black)
                        
                        Menu {
                            Button("30 seconds") { timerDuration = 30 }
                            Button("1 minute") { timerDuration = 60 }
                            Button("2 minutes") { timerDuration = 120 }
                            Button("5 minutes") { timerDuration = 300 }
                            Button("No timer") { timerDuration = 0 }
                        } label: {
                            HStack {
                                Text(timerDuration == 0 ? "No timer" : formatTime(timerDuration))
                                    .foregroundColor(.gray)
                                Spacer()
                                Image(systemName: "chevron.down")
                                    .foregroundColor(.gray)
                            }
                            .padding()
                            .background(Color.white.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                        }
                    }
                    .padding(.horizontal, 30)
                    
                    Spacer()
                    
                    // Start Button
                    Button(action: startTrivia) {
                        Text("Start Trivia")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .cornerRadius(25)
                    }
                    .padding(.horizontal, 30)
                    .padding(.bottom, 30)
                    .disabled(networkManager.isLoading)
                }
                .background(Color.white.opacity(0.9))
                .cornerRadius(20, corners: [.topLeft, .topRight])
            }
        }
#if os(iOS)
        .navigationBarHidden(true)
#endif
        .alert("Error", isPresented: $showingAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
        .sheet(isPresented: $showCategoryPicker) {
            CategoryPickerView(selectedCategory: $selectedCategory)
        }
#if os(iOS)
        .fullScreenCover(isPresented: $showingGameView) {
            GameView(questions: questions, timerDuration: timerDuration)
        }
#else
        .sheet(isPresented: $showingGameView) {
            GameView(questions: questions, timerDuration: timerDuration)
        }
#endif
    }
    
    private func startTrivia() {
        networkManager.fetchTriviaQuestions(
            amount: Int(numberOfQuestions),
            category: selectedCategory,
            difficulty: selectedDifficulty,
            type: selectedType
        ) { result in
            switch result {
            case .success(let fetchedQuestions):
                if fetchedQuestions.isEmpty {
                    alertMessage = "No questions available for the selected criteria."
                    showingAlert = true
                } else {
                    questions = fetchedQuestions
                    showingGameView = true
                }
            case .failure(let error):
                alertMessage = error.localizedDescription
                showingAlert = true
            }
        }
    }
    
    private func formatTime(_ seconds: Int) -> String {
        if seconds < 60 {
            return "\(seconds) seconds"
        } else if seconds == 60 {
            return "1 minute"
        } else {
            let minutes = seconds / 60
            return "\(minutes) minutes"
        }
    }
}

// Category Picker Sheet
struct CategoryPickerView: View {
    @Binding var selectedCategory: TriviaCategory
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            List(TriviaCategory.allCases, id: \.self) { category in
                Button(action: {
                    selectedCategory = category
                    dismiss()
                }) {
                    HStack {
                        Text(category.displayName)
                            .foregroundColor(.primary)
                        Spacer()
                        if selectedCategory == category {
                            Image(systemName: "checkmark")
                                .foregroundColor(.blue)
                        }
                    }
                }
            }
            .navigationTitle("Select Category")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
#if os(iOS)
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
#else
                ToolbarItem {
                    Button("Done") {
                        dismiss()
                    }
                }
#endif
            }
        }
    }
}

// Custom corner radius extension without UIKit
fileprivate struct CornerRadii: OptionSet {
    let rawValue: Int
    static let topLeft     = CornerRadii(rawValue: 1 << 0)
    static let topRight    = CornerRadii(rawValue: 1 << 1)
    static let bottomLeft  = CornerRadii(rawValue: 1 << 2)
    static let bottomRight = CornerRadii(rawValue: 1 << 3)
    static let all: CornerRadii = [.topLeft, .topRight, .bottomLeft, .bottomRight]
}

fileprivate struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: CornerRadii = .all

    func path(in rect: CGRect) -> Path {
        let tl = corners.contains(.topLeft) ? radius : 0
        let tr = corners.contains(.topRight) ? radius : 0
        let bl = corners.contains(.bottomLeft) ? radius : 0
        let br = corners.contains(.bottomRight) ? radius : 0

        var path = Path()
        let w = rect.width
        let h = rect.height

        // Ensure radii do not exceed half of width/height
        let tlr = min(min(tl, h/2), w/2)
        let trr = min(min(tr, h/2), w/2)
        let blr = min(min(bl, h/2), w/2)
        let brr = min(min(br, h/2), w/2)

        // Start at top-left corner
        path.move(to: CGPoint(x: tlr, y: 0))
        // Top edge to top-right
        path.addLine(to: CGPoint(x: w - trr, y: 0))
        // Top-right corner arc
        if trr > 0 {
            path.addArc(center: CGPoint(x: w - trr, y: trr), radius: trr, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
        }
        // Right edge to bottom-right
        path.addLine(to: CGPoint(x: w, y: h - brr))
        // Bottom-right corner arc
        if brr > 0 {
            path.addArc(center: CGPoint(x: w - brr, y: h - brr), radius: brr, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
        }
        // Bottom edge to bottom-left
        path.addLine(to: CGPoint(x: blr, y: h))
        // Bottom-left corner arc
        if blr > 0 {
            path.addArc(center: CGPoint(x: blr, y: h - blr), radius: blr, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
        }
        // Left edge to top-left
        path.addLine(to: CGPoint(x: 0, y: tlr))
        // Top-left corner arc
        if tlr > 0 {
            path.addArc(center: CGPoint(x: tlr, y: tlr), radius: tlr, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        }
        path.closeSubpath()
        return path
    }
}

fileprivate extension View {
    func cornerRadius(_ radius: CGFloat, corners: CornerRadii) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

#Preview {
    OptionsView()
}
