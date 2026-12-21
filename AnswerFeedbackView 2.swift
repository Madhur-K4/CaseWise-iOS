import SwiftUI

struct AnswerFeedbackView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var navigateToPerformance = false

    let isCorrect: Bool
    let isLastQuestion: Bool
    let whyRightText: String
    let keyTakeawayText: String
    var onNext: (() -> Void)? = nil

    var body: some View {
        ZStack {
            CaseWisePalette.background.ignoresSafeArea()
            VStack(spacing: 0) {

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 32) {
                        VStack(spacing: 12) {
                            Image(systemName: isCorrect ? "checkmark" : "xmark")
                                .font(.title.weight(.bold))
                                .foregroundStyle(isCorrect ? Color(red: 0.15, green: 0.65, blue: 0.35) : Color.red)
                                .frame(width: 78, height: 78)
                                .background(isCorrect ? CaseWisePalette.greenChipFill : Color.red.opacity(0.12), in: Circle())
                            Text(isCorrect ? "Correct" : "Incorrect")
                                .font(.title.weight(.bold))
                                .foregroundStyle(isCorrect ? Color(red: 0.15, green: 0.65, blue: 0.35) : Color.red)
                        }.padding(.top, 12)

                        VStack(alignment: .leading, spacing: 12) {
                            Text(isCorrect ? "Why This Is Right" : "Explanation")
                                .font(.caption.weight(.bold)).foregroundStyle(.secondary)
                            Text(whyRightText).font(.subheadline).textSelection(.enabled)
                        }.frame(maxWidth: .infinity, alignment: .leading)

                        VStack(alignment: .leading, spacing: 12) {
                            Label("Key Takeaway", systemImage: "lightbulb")
                                .font(.caption.weight(.bold))
                            Text(keyTakeawayText).font(.subheadline.weight(.semibold)).textSelection(.enabled)
                        }.padding(16).frame(maxWidth: .infinity, alignment: .leading)
                            .background(CaseWisePalette.chip, in: RoundedRectangle(cornerRadius: 20))
                    }.padding(.horizontal, 24).padding(.bottom, 24)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Button {
                    if isLastQuestion {
                        navigateToPerformance = true
                    } else {
                        onNext?()
                        dismiss()
                    }
                } label: {
                    Text(isLastQuestion ? "Check Progress" : "Next Question")
                        .font(.headline).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).frame(minHeight: 50).background(CaseWisePalette.primaryFill, in: Capsule())
                }.padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 12)
            }
        }
        .navigationTitle("Answer Feedback")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $navigateToPerformance) {
            PerformanceView()
        }
    }
}

#Preview {
    NavigationStack {
        AnswerFeedbackView(isCorrect: true, isLastQuestion: false,
                           whyRightText: "Quiz explanation from the selected question.",
                           keyTakeawayText: "A principle from the linked case record.")
            .environmentObject(ProgressStore())
    }
}
