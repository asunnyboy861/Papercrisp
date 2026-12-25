import SwiftUI
import UIKit

struct FeedbackSubject: Identifiable, Equatable {
    let canonical: String
    let icon: String
    var id: String { canonical }
}

struct ContactSupportView: View {
    private let subjects: [FeedbackSubject] = [
        FeedbackSubject(canonical: "General", icon: "bubble.left.fill"),
        FeedbackSubject(canonical: "Feature Suggestion", icon: "lightbulb.fill"),
        FeedbackSubject(canonical: "Bug Report", icon: "ant.fill"),
        FeedbackSubject(canonical: "Usage Question", icon: "questionmark.circle.fill"),
        FeedbackSubject(canonical: "Performance Issue", icon: "gauge.with.dots.needle.67percent"),
        FeedbackSubject(canonical: "UI Improvement", icon: "paintpalette.fill"),
        FeedbackSubject(canonical: "Other", icon: "ellipsis.circle.fill")
    ]

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    @State private var selectedSubject: String = "General"
    @State private var customSubject: String = ""
    @State private var name: String = ""
    @State private var email: String = ""
    @State private var message: String = ""
    @State private var isSubmitting: Bool = false
    @State private var bannerText: String?
    @State private var bannerStyle: CrispBanner.Style = .success
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case customSubject, name, email, message
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedEmail: String { email.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedMessage: String { message.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedCustomSubject: String { customSubject.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isEmailValid: Bool {
        let pattern = "^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
        return trimmedEmail.range(of: pattern, options: .regularExpression) != nil
    }
    private var effectiveSubject: String {
        selectedSubject == "Other" ? trimmedCustomSubject : selectedSubject
    }
    private var isFormValid: Bool {
        !trimmedName.isEmpty && isEmailValid && !effectiveSubject.isEmpty && !trimmedMessage.isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                subjectSection
                fieldContainer(label: Text("Name"), error: nil) {
                    TextField("Your name", text: $name)
                        .textContentType(.name)
                        .focused($focusedField, equals: .name)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .email }
                        .accessibilityLabel(Text("Your name"))
                }
                fieldContainer(label: Text("Email"), error: emailError) {
                    TextField("yourname@example.com", text: $email)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .email)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .message }
                        .accessibilityLabel(Text("Email address"))
                }
                messageSection
                submitSection
                if let bannerText {
                    CrispBanner(text: bannerText, style: bannerStyle)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
                Text("We only use your email to respond to this feedback.")
                    .font(.footnote)
                    .foregroundStyle(Color.crispInkSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .multilineTextAlignment(.center)
                    .accessibilityLabel(Text("We only use your email to respond to this feedback."))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.pageBackground.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(Text("Contact Support"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
            }
        }
        .onChange(of: message) { _, newValue in
            if newValue.count > 1000 { message = String(newValue.prefix(1000)) }
        }
    }

    private var emailError: String? {
        if !trimmedEmail.isEmpty && !isEmailValid {
            return String(localized: "Enter a valid email address.")
        }
        return nil
    }

    private var subjectSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("What's this about?")
                .font(.headline)
                .foregroundStyle(Color.crispInk)
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(subjects.prefix(6)) { subject in
                    subjectTile(subject, fullWidth: false)
                }
            }
            if let other = subjects.last {
                subjectTile(other, fullWidth: true)
            }
            if selectedSubject == "Other" {
                VStack(alignment: .leading, spacing: 6) {
                    TextField("What is it about?", text: $customSubject)
                        .textInputAutocapitalization(.sentences)
                        .focused($focusedField, equals: .customSubject)
                        .accessibilityLabel(Text("Custom subject"))
                        .padding(.horizontal, 14)
                        .frame(minHeight: 48)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(focusedField == .customSubject ? Color.crispCobalt : Color.crispHairline, lineWidth: focusedField == .customSubject ? 1.5 : 1)
                        )
                    if trimmedCustomSubject.isEmpty {
                        Text("Please add a subject.")
                            .font(.caption)
                            .foregroundStyle(Color.crispDanger)
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: selectedSubject)
        .accessibilityElement(children: .contain)
    }

    private func subjectTile(_ subject: FeedbackSubject, fullWidth: Bool) -> some View {
        let isSelected = selectedSubject == subject.canonical
        return Button {
            selectedSubject = subject.canonical
        } label: {
            if fullWidth {
                HStack(spacing: 10) {
                    Image(systemName: subject.icon)
                        .font(.system(size: 18, weight: .semibold))
                        .frame(width: 28)
                    Text(LocalizedStringKey(subject.canonical))
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.body)
                    }
                }
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(isSelected ? Color.crispCobalt : Color.crispSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .foregroundStyle(isSelected ? Color.white : Color.crispInk)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(isSelected ? Color.clear : Color.crispHairline, lineWidth: 1)
                )
            } else {
                VStack(spacing: 8) {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: subject.icon)
                            .font(.system(size: 20, weight: .semibold))
                            .frame(height: 24)
                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption)
                                .offset(x: 14, y: -8)
                        }
                    }
                    Text(LocalizedStringKey(subject.canonical))
                        .font(.caption.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, minHeight: 78)
                .background(isSelected ? Color.crispCobalt : Color.crispSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .foregroundStyle(isSelected ? Color.white : Color.crispInk)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(isSelected ? Color.clear : Color.crispHairline, lineWidth: 1)
                )
                .scaleEffect(isSelected ? 1.02 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(LocalizedStringKey(subject.canonical)))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func fieldContainer<Content: View>(label: Text, error: String?, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            label
                .font(.headline)
                .foregroundStyle(Color.crispInk)
            content()
                .padding(.horizontal, 14)
                .frame(minHeight: 50)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.crispHairline, lineWidth: 1)
                )
            if let error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(Color.crispDanger)
            }
        }
    }

    private var messageSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Message")
                .font(.headline)
                .foregroundStyle(Color.crispInk)
            VStack(alignment: .leading, spacing: 4) {
                ZStack(alignment: .topLeading) {
                    if message.isEmpty {
                        Text("Tell us what's on your mind...")
                            .font(.body)
                            .foregroundStyle(Color.crispInkSecondary.opacity(0.75))
                            .padding(.top, 9)
                            .padding(.leading, 5)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $message)
                        .focused($focusedField, equals: .message)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 140)
                        .accessibilityLabel(Text("Message"))
                }
                HStack {
                    Spacer()
                    Text("\(message.count) / 1000")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(Color.crispInkSecondary)
                }
            }
            .padding(10)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(focusedField == .message ? Color.crispCobalt : Color.crispHairline, lineWidth: focusedField == .message ? 1.5 : 1)
            )
        }
    }

    private var submitSection: some View {
        Button {
            submit()
        } label: {
            HStack(spacing: 8) {
                if isSubmitting {
                    ProgressView()
                        .tint(.white)
                }
                Text(isSubmitting ? "Sending…" : "Send feedback")
            }
        }
        .buttonStyle(CrispPrimaryButtonStyle())
        .disabled(!isFormValid || isSubmitting)
        .accessibilityLabel(Text("Send feedback"))
        .accessibilityHint(Text("Sends your feedback to the Papercrisp team."))
    }

    private func submit() {
        guard isFormValid, !isSubmitting else { return }
        focusedField = nil
        bannerText = nil
        isSubmitting = true
        let payloadSubject = effectiveSubject
        let payloadName = trimmedName
        let payloadEmail = trimmedEmail
        let payloadMessage = trimmedMessage
        Task {
            do {
                try await FeedbackService.submit(name: payloadName, email: payloadEmail, subject: payloadSubject, message: payloadMessage, appName: "Papercrisp")
                await MainActor.run {
                    isSubmitting = false
                    bannerStyle = .success
                    bannerText = String(localized: "Thank you! Your feedback has been sent.")
                    name = ""
                    email = ""
                    message = ""
                    customSubject = ""
                    selectedSubject = "General"
                }
            } catch {
                await MainActor.run {
                    isSubmitting = false
                    bannerStyle = .error
                    let description = (error as? LocalizedError)?.errorDescription ?? String(localized: "Something went wrong. Please try again.")
                    bannerText = description
                }
            }
        }
    }
}
