//
//  ProfileInformationView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 25/10/26.
//

import Foundation
import SwiftUI

/// Edits the on-device profile. The name is shown on Home and Profile.
struct ProfileInformationView: View {
    @AppStorage(AppSession.profileNameKey) private var name = ""
    @AppStorage(AppSession.profileEmailKey) private var email = ""

    var body: some View {
        Form {
            Section {
                VStack(spacing: 8) {
                    ProfilePhotoEditor(name: name, size: 96)
                    Text("Tap to change photo").font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }

            Section {
                TextField("Name", text: $name)
                    .textContentType(.name)
                    .textInputAutocapitalization(.words)
                    .submitLabel(.done)
                TextField("Email", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
            } footer: {
                Text("Saved only on this device. Your name and photo appear on Home and Profile.")
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Profile Information")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { ProfileInformationView() }
}
