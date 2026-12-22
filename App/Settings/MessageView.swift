import SwiftUI
import AMCore

/// Send a message: the form the app draws (mock round 9), with the About page form's fields, checks and lines:
/// Email; Phone, optional, with the country list and its calling code; Message; "My message may be published
/// anonymously.", on; "What happens to your message", which opens the privacy page; Send.
///
/// It posts nowhere yet. Sending is behind `MessageView.sendingEnabled`, which is off: the plan (v2) had Send a
/// message open the contact page in Safari so the privacy label lists no contact data, and the message service, its
/// address and the privacy label's answer are the owner's to decide first (NOTES, sitting 3).
struct MessageView: View {
    /// Off until the owner decides on the message service and the privacy label. While off, Send checks the fields
    /// and hands over to the About page's form in Safari. Unused while `Provisional.messageRoute` is `.safari`.
    static let sendingEnabled = false

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var email = ""
    @State private var phone = ""
    @State private var country = Country.list.first ?? Country(name: "United States (+1)", code: "1", region: "US")
    @State private var message = ""
    @State private var isPublic = true
    @State private var emailLine: String?
    @State private var phoneLine: String?
    @State private var messageLine: String?
    @State private var formLine: String?
    @State private var sending = false
    @State private var done = false

    var body: some View {
        ScrollView {
            if done {
                Text(MessageCheck.thanks)
                    .font(Theme.serif(21)).foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 28)
                    .padding(.horizontal, CGFloat(Layout.side))
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    label("Email")
                    field { TextField("", text: $email).keyboardType(.emailAddress).textContentType(.emailAddress)
                        .textInputAutocapitalization(.never).autocorrectionDisabled() }
                    say(emailLine)

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        SmallCapsLabel(text: "Phone")
                        Text("optional").font(Theme.serif(15).italic()).foregroundStyle(Theme.grey)
                    }
                    .padding(.top, 22).padding(.bottom, 8)
                    Menu {
                        Picker("Country", selection: $country) {
                            ForEach(Country.list) { c in Text(c.name).tag(c) }
                        }
                    } label: {
                        HStack {
                            Text(country.name).font(Theme.sans(17)).foregroundStyle(Theme.ink)
                            Spacer()
                            InkIcon("am-chevron-down", size: 16).foregroundStyle(Theme.grey)
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Theme.tint))
                    }
                    HStack(spacing: 0) {
                        Text("+\(country.code)").font(Theme.sans(17)).foregroundStyle(Theme.grey)
                            .padding(.horizontal, 12)
                        Rectangle().fill(Theme.hair).frame(width: 1, height: 28)
                        TextField("", text: $phone).keyboardType(.phonePad).textContentType(.telephoneNumber)
                            .padding(.horizontal, 12)
                    }
                    .frame(minHeight: 44)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Theme.tint))
                    .padding(.top, 8)
                    say(phoneLine)

                    label("Message").padding(.top, 6)
                    field { TextField("", text: $message, axis: .vertical).lineLimit(5...20) }
                    say(messageLine)

                    Toggle(isOn: $isPublic) {
                        Text("My message may be published anonymously.").font(Theme.sans(17)).foregroundStyle(Theme.ink)
                    }
                    .tint(Theme.ink)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Theme.tint))
                    .padding(.top, 18)
                    Button {
                        model.open(URL(string: "https://artificial-minds.org/privacy/privacy.html")!)
                    } label: {
                        Text("What happens to your message").font(Theme.sans(15)).underline().foregroundStyle(Theme.inkSoft)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 12)

                    say(formLine)
                    let sendTitle: String = sending ? "Sending" : "Send"
                    Button { send() } label: { Text(sendTitle).frame(maxWidth: .infinity) }   // full width, as the mock
                        .buttonStyle(PillButtonStyle())
                        .disabled(sending)
                        .padding(.top, 14)
                }
                .padding(.horizontal, CGFloat(Layout.side))
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
        }
        .background(Theme.paper)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                SmallCapsLabel(text: Words.sendMessage, color: Theme.ink)
                    .font(Theme.serif(17, relativeTo: .headline).lowercaseSmallCaps())
                    .accessibilityAddTraits(.isHeader)
            }
        }
    }

    private func label(_ text: String) -> some View {
        SmallCapsLabel(text: text).padding(.top, 16).padding(.bottom, 8)
    }

    private func field<F: View>(@ViewBuilder _ content: () -> F) -> some View {
        content()
            .font(Theme.sans(17))
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 8).fill(Theme.tint))
    }

    @ViewBuilder
    private func say(_ line: String?) -> some View {
        if let line {
            Text(line).font(Theme.sans(15)).foregroundStyle(Theme.red).padding(.top, 6)
        }
    }

    private func send() {
        formLine = nil
        emailLine = MessageCheck.email(email)
        switch MessageCheck.phone(phone, callingCode: country.code) {
        case .success(let p): phoneLine = nil; if !p.shown.isEmpty { phone = p.shown }
        case .failure(let e): phoneLine = e.line
        }
        messageLine = MessageCheck.message(message)
        guard emailLine == nil, phoneLine == nil, messageLine == nil else { return }
        #if AM_ISOLATED_REGRESSION
        return
        #else
        guard Self.sendingEnabled else {
            // Nothing is sent from the app while sending is off: the About page's form takes the message, in Safari.
            openURL(Provisional.messageFormURL)
            return
        }
        sending = true
        Task {
            try? await Task.sleep(for: .milliseconds(700))
            sending = false
            if !model.online { formLine = MessageCheck.couldNotSend; return }
            done = true
        }
        #endif
    }
}

/// The About page form's country list (App/Resources/countries.json): name with code, calling code, region.
struct Country: Identifiable, Hashable {
    var name: String
    var code: String
    var region: String
    var id: String { region + code }

    static let list: [Country] = {
        guard let u = Bundle.main.url(forResource: "countries", withExtension: "json"),
              let d = try? Data(contentsOf: u),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let rows = o["countries"] as? [[String]] else { return [] }
        return rows.compactMap { r in r.count == 3 ? Country(name: r[0], code: r[1], region: r[2]) : nil }
    }()
}
