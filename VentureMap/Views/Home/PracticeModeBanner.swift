import SwiftUI

/// A static banner shown on the home screen only while browsing as a guest,
/// reminding them that their data isn't being saved. No state, no
/// parameters that change behavior — just a fixed piece of UI.
struct PracticeModeBanner: View {
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "sparkles")
            // No line limit: at accessibility sizes two lines would
            // truncate the not-saved warning.
            Text("Practice mode: nothing is saved. Create a profile in the Profile tab to keep your work.")
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(Color.ventureGreen, in: RoundedRectangle(cornerRadius: 10))
    }
}
