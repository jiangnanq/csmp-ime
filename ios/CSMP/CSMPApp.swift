import SwiftUI

@main
struct CSMPApp: App {
    var body: some Scene {
        WindowGroup {
            TabView {
                StartView().tabItem { Label("开始", systemImage: "keyboard") }
                GuideView().tabItem { Label("用法", systemImage: "book") }
                AboutView().tabItem { Label("关于", systemImage: "info.circle") }
            }
            .tint(Color(red: 0.60, green: 0.22, blue: 0.13))
        }
    }
}

struct StartView: View {
    @Environment(\.scenePhase) private var phase
    @State private var enabled = false
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if enabled {
                        Label("键盘已添加", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                    } else {
                        Text("1. 点下面的按钮打开设置，进入「键盘」")
                        Text("2. 打开「圣经经文输入法」")
                        Button("打开设置") {
                            if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
                        }
                    }
                } header: { Text("添加键盘") } footer: {
                    Text(enabled ? "打字时长按地球键，选「圣经经文输入法」。" : "也可以在「设置 → 通用 → 键盘 → 键盘 → 添加新键盘」里添加。不需要打开「允许完全访问」。")
                }
                Section {
                    TextEditor(text: $text)
                        .frame(minHeight: 150)
                        .focused($focused)
                        .accessibilityLabel("试一试")
                    if !text.isEmpty {
                        HStack {
                            Button("拷贝") { UIPasteboard.general.string = text }
                            Spacer()
                            Button("清空", role: .destructive) { text = "" }
                        }.buttonStyle(.borderless)
                    }
                } header: { Text("试一试") } footer: {
                    Text("点「章节」打 yhfy3:16，或点「搜经文」打 shenaishiren。")
                }
            }
            .navigationTitle("圣经经文输入法")
            .scrollDismissesKeyboard(.interactively)
        }
        .onAppear(perform: check)
        .onChange(of: phase) { _ in check() }
    }

    private func check() {
        let list = UserDefaults.standard.stringArray(forKey: "AppleKeyboards") ?? []
        enabled = list.contains { $0.hasPrefix(Bundle.main.bundleIdentifier! + ".") }
    }
}

struct GuideView: View {
    private func row(_ keys: String, _ result: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(keys).font(.system(.body, design: .monospaced)).foregroundStyle(.tint)
            Spacer()
            Text(result).multilineTextAlignment(.trailing).foregroundStyle(.secondary)
        }.accessibilityElement(children: .combine)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    row("yhfy3:16", "约翰福音 3:16")
                    row("chuang3:1-3", "创世记 3:1-3")
                    row("shi23", "诗篇 23 章，逐节选")
                    row("jud5", "犹大书第 5 节")
                } header: { Text("章节") } footer: {
                    Text("书卷可以打首字母（csj）、全拼（chuangshiji）、简称（chuang、linqian）或英文缩写（gen、1co）。上方可以换格式：经文带出处、只要经文或只要出处。")
                }
                Section {
                    row("shenaishiren", "神爱世人……")
                    row("aishihengjiurennai", "爱是恒久忍耐……")
                    row("yhhswdmz", "耶和华是我的牧者……")
                } header: { Text("搜经文") } footer: {
                    Text("按读音查找，常被引用的经文排前面。同音的词（男人、南人）在上方点选。已经打了拼音时，点候选条右边的放大镜可以直接拿它搜经文。")
                }
                Section {
                    row("rq  sj  xq", "日期  时间  星期")
                    row("srf", "首字母：输入法")
                    row("空格左右滑", "移动光标")
                    row("` 和 ``", "同电脑版：搜索和引用")
                } header: { Text("打字") }
                Section {
                    Text("双拼、简体繁体、标点、经文默认格式都在键盘上的齿轮里设置。")
                } header: { Text("设置") }
            }.navigationTitle("用法")
        }
    }
}

struct AboutView: View {
    private var version: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "" }
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("版本", value: version)
                    Text("完全离线。键盘不联网、不要求「完全访问」，输入习惯只保存在这部手机上。")
                }
                Section("帮助与声明") {
                    Link("使用帮助", destination: URL(string: "https://jiangnanq.github.io/csmp-ime/ios-help.html")!)
                    Link("隐私声明", destination: URL(string: "https://jiangnanq.github.io/csmp-ime/ios-privacy.html")!)
                    Link("法律声明与开源许可", destination: URL(string: "https://jiangnanq.github.io/csmp-ime/ios-legal.html")!)
                }
                Section("数据来源") {
                    Text("经文：《新标点和合本》简体，取自 eBible.org，版权说明见「法律声明」")
                    Text("词库：雾凇拼音 rime-ice（GPL-3.0）")
                    Text("简繁转换：OpenCC（Apache-2.0）")
                    Text("符号表：Rime（LGPL-3.0）")
                }
            }.navigationTitle("关于")
        }
    }
}
