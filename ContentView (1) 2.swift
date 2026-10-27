import SwiftUI
import AuthenticationServices

struct ContentView: View {
    @State private var navigateToSyllabus = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background Color extending into safe areas
                Color(red: 0.95, green: 0.93, blue: 0.88)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    Spacer()
                    
                    // Header Section
                    VStack(spacing: 10) {
                        BuildingIconShape()
                            .stroke(Color.gray.opacity(0.4), lineWidth: 1.5)
                            .frame(width: 30, height: 26)
                        
                        Text("CASEWISE")
                            .font(.system(size: 26, weight: .bold, design: .serif))
                            .foregroundColor(.black)
                            .tracking(2.0)
                        
                        Text("Learn law through real cases")
                            .font(.system(size: 15, weight: .regular, design: .default))
                            .foregroundColor(Color(red: 0.45, green: 0.52, blue: 0.55))
                    }
                    
                    Spacer()
                    
                    // Large Central Illustration
                    BuildingIconShape()
                        .stroke(
                            Color(red: 0.22, green: 0.22, blue: 0.22),
                            style: StrokeStyle(lineWidth: 5.5, lineCap: .round, lineJoin: .round)
                        )
                        .frame(width: 170, height: 130)
                        .padding(.vertical, 16)
                    
                    Spacer()
                    
                    // Action Buttons & Terms
                    VStack(spacing: 14) {
                        // 1. Apple Sign-In Button
                        SignInWithAppleButton(
                            .continue,
                            onRequest: { request in
                                request.requestedScopes = [.fullName, .email]
                            },
                            onCompletion: { result in
                                navigateToSyllabus = true
                            }
                        )
                        .signInWithAppleButtonStyle(.black)
                        .frame(height: 52)
                        .cornerRadius(26)
                        
                        // 2. Google Sign-In Button
                        Button(action: {
                            navigateToSyllabus = true
                        }) {
                            HStack(spacing: 8) {
                                Text("Continue with Google")
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color.white)
                            .cornerRadius(26)
                            .overlay(
                                RoundedRectangle(cornerRadius: 26)
                                    .stroke(Color.black.opacity(0.06), lineWidth: 1)
                            )
                        }
                        
                        // Terms Text
                        VStack(spacing: 3) {
                            Text("By continuing, you agree to our")
                            HStack(spacing: 4) {
                                Button("Terms of Use") {}
                                    .underline()
                                Text("and")
                                Button("Privacy Policy.") {}
                                    .underline()
                            }
                        }
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(Color.gray.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .padding(.top, 6)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 12)
                }
            }
            .navigationDestination(isPresented: $navigateToSyllabus) {
                SyllabusUploadView()
            }
        }
    }
}

// MARK: - Vector Drawing for Building Icon
struct BuildingIconShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        let roofHeight = rect.height * 0.36
        path.move(to: CGPoint(x: rect.width * 0.08, y: roofHeight))
        path.addLine(to: CGPoint(x: rect.width * 0.5, y: 0))
        path.addLine(to: CGPoint(x: rect.width * 0.92, y: roofHeight))
        path.closeSubpath()
        
        let pillarTop = rect.height * 0.48
        let pillarBottom = rect.height * 0.88
        let xPositions = [0.18, 0.39, 0.61, 0.82]
        
        for xRatio in xPositions {
            let x = rect.width * xRatio
            path.move(to: CGPoint(x: x, y: pillarTop))
            path.addLine(to: CGPoint(x: x, y: pillarBottom))
        }
        
        path.move(to: CGPoint(x: rect.width * 0.05, y: rect.height))
        path.addLine(to: CGPoint(x: rect.width * 0.95, y: rect.height))
        
        return path
    }
}

#Preview {
    ContentView()
}
