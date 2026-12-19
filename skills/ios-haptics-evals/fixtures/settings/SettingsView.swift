import SwiftUI

struct SettingsView: View {
    @State private var notifications = true
    @State private var darkMode = false
    @State private var confirmDelete = false
    @State private var deleted = false

    var body: some View {
        NavigationStack {
            List {
                Section("Account") {
                    NavigationLink("Profile") { Text("Profile") }
                    NavigationLink("Subscription") { Text("Subscription") }
                }
                Section("Preferences") {
                    Toggle("Notifications", isOn: $notifications)
                    Toggle("Dark mode", isOn: $darkMode)
                }
                Section {
                    Button("Rate the app") { }
                    Button("Send feedback") { }
                    Button("Sign out") { }
                }
                Section {
                    Button("Delete account", role: .destructive) { confirmDelete = true }
                }
                if deleted {
                    Label("Account deleted", systemImage: "checkmark.circle.fill")
                }
            }
            .navigationTitle("Settings")
            .confirmationDialog("Delete your account?", isPresented: $confirmDelete) {
                Button("Delete", role: .destructive) { deleted = true }
            }
        }
    }
}
