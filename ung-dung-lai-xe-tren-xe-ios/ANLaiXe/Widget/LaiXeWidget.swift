import WidgetKit
import SwiftUI
import ActivityKit

/// Bo widget: (1) widget man hinh chinh / khoa "Đơn tiếp theo" + nut, (2) Live Activity cua chuyen
/// (Dynamic Island + man khoa + tu hien tren CarPlay Dashboard — docs/137 muc 2).
@main
struct LaiXeWidgetBundle: WidgetBundle {
    var body: some Widget {
        DonTiepTheoWidget()
        if #available(iOS 16.1, *) { ChuyenLiveActivity() }
    }
}

// ----------------------------------------------------------------- Widget man hinh / khoa
struct MucDon: TimelineEntry {
    let date: Date
    let don: DonTiepTheo
}

struct NhaCungCap: TimelineProvider {
    func placeholder(in context: Context) -> MucDon { MucDon(date: Date(), don: .trong) }
    func getSnapshot(in context: Context, completion: @escaping (MucDon) -> Void) {
        completion(MucDon(date: Date(), don: KhoChung.doc()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<MucDon>) -> Void) {
        let e = MucDon(date: Date(), don: KhoChung.doc())
        // lam moi dinh ky; app cung chu dong reload khi co thay doi (WidgetCenter)
        completion(Timeline(entries: [e], policy: .after(Date().addingTimeInterval(60))))
    }
}

struct DonTiepTheoWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AN_DonTiepTheo", provider: NhaCungCap()) { muc in
            DonTiepTheoView(don: muc.don)
        }
        .configurationDisplayName("AN Đơn tiếp theo")
        .description("Đơn giao tiếp theo của chuyến.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

struct DonTiepTheoView: View {
    let don: DonTiepTheo
    @Environment(\.widgetFamily) var co

    var body: some View {
        if !don.coChuyen {
            VStack(alignment: .leading, spacing: 4) {
                Text("AN Lái xe").font(.caption).bold()
                Text("Chưa có chuyến\nKeine Tour").font(.caption2).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).padding(8)
        } else if don.soConLai == 0 {
            VStack(alignment: .leading, spacing: 4) {
                Text("Giao xong hết ✓").font(.caption).bold()
                Text("Alles zugestellt").font(.caption2).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).padding(8)
        } else {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text("#\(don.soHienThi)").font(.caption2).bold()
                    Spacer()
                    Text("\(don.daGiao)/\(don.tongDiem)").font(.caption2).foregroundStyle(.secondary)
                }
                Text(don.diaChi).font(.caption).lineLimit(2)
                if co != .accessoryRectangular {
                    Text(don.dongTien).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                    Spacer(minLength: 0)
                    HStack(spacing: 6) {
                        if let u = don.urlChay {
                            Link(destination: u) {
                                Label("Chạy", systemImage: "map").font(.caption2)
                                    .padding(.vertical, 4).padding(.horizontal, 8)
                                    .background(.blue, in: Capsule()).foregroundStyle(.white)
                            }
                        }
                        if #available(iOS 17.0, *), let id = don.diemId {
                            Button(intent: DaGiaoWidgetIntent(diemId: id)) {
                                Label("Đã giao", systemImage: "checkmark").font(.caption2)
                                    .padding(.vertical, 4).padding(.horizontal, 8)
                                    .background(.green, in: Capsule()).foregroundStyle(.white)
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).padding(8)
        }
    }
}

// ----------------------------------------------------------------- Live Activity (CarPlay Dashboard)
@available(iOS 16.1, *)
struct ChuyenLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ChuyenActivityAttributes.self) { ngu in
            // Man khoa / banner / CarPlay Dashboard
            LiveActivityThanLon(attr: ngu.attributes, tt: ngu.state)
                .padding(12)
                .activityBackgroundTint(Color.black.opacity(0.35))
        } dynamicIsland: { ngu in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text("#\(ngu.state.soHienThi)").font(.caption).bold()
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(ngu.state.daGiao)/\(ngu.state.tongDiem)").font(.caption)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(ngu.state.xongHet ? "Giao xong hết" : ngu.state.diaChi).font(.caption).lineLimit(2)
                }
                DynamicIslandExpandedRegion(.bottom) { nutSort(ngu.state) }
            } compactLeading: {
                Image(systemName: "shippingbox")
            } compactTrailing: {
                Text(ngu.state.xongHet ? "✓" : "\(ngu.state.soConLai)").font(.caption2)
            } minimal: {
                Image(systemName: "shippingbox")
            }
        }
    }

    @ViewBuilder private func nutSort(_ s: ChuyenActivityAttributes.ContentState) -> some View {
        if !s.xongHet {
            HStack(spacing: 8) {
                if let u = banDoURL(s) {
                    Link(destination: u) { Label("Chạy", systemImage: "map").font(.caption2) }
                }
                if #available(iOS 17.0, *), let id = s.diemId {
                    Button(intent: DaGiaoWidgetIntent(diemId: id)) { Label("Đã giao", systemImage: "checkmark").font(.caption2) }
                }
            }
        }
    }

    private func banDoURL(_ s: ChuyenActivityAttributes.ContentState) -> URL? {
        if let la = s.lat, let ln = s.lng {
            return URL(string: String(format: "http://maps.apple.com/?daddr=%.6f,%.6f&dirflg=d", la, ln))
        }
        guard !s.diaChi.isEmpty, let e = s.diaChi.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { return nil }
        return URL(string: "http://maps.apple.com/?daddr=\(e)&dirflg=d")
    }
}

@available(iOS 16.1, *)
struct LiveActivityThanLon: View {
    let attr: ChuyenActivityAttributes
    let tt: ChuyenActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(attr.demo ? "DEMO · \(attr.quanTen)" : attr.quanTen).font(.caption).bold()
                Spacer()
                Text("Đã giao \(tt.daGiao)/\(tt.tongDiem)").font(.caption2).foregroundStyle(.secondary)
            }
            if tt.xongHet {
                Text("Giao xong hết · Alles zugestellt").font(.subheadline).bold()
            } else {
                Text("#\(tt.soHienThi) · \(tt.diaChi)").font(.subheadline).lineLimit(2)
                Text(tt.dongTien).font(.caption2).foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    if let u = banDoURL() {
                        Link(destination: u) {
                            Label("Chạy · Navi", systemImage: "map")
                                .font(.caption).padding(.vertical, 5).padding(.horizontal, 10)
                                .background(.blue, in: Capsule()).foregroundStyle(.white)
                        }
                    }
                    if #available(iOS 17.0, *), let id = tt.diemId {
                        Button(intent: DaGiaoWidgetIntent(diemId: id)) {
                            Label("Đã giao · Zugestellt", systemImage: "checkmark")
                                .font(.caption).padding(.vertical, 5).padding(.horizontal, 10)
                                .background(.green, in: Capsule()).foregroundStyle(.white)
                        }.buttonStyle(.plain)
                    }
                }.padding(.top, 2)
            }
        }
    }

    private func banDoURL() -> URL? {
        if let la = tt.lat, let ln = tt.lng {
            return URL(string: String(format: "http://maps.apple.com/?daddr=%.6f,%.6f&dirflg=d", la, ln))
        }
        guard !tt.diaChi.isEmpty, let e = tt.diaChi.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { return nil }
        return URL(string: "http://maps.apple.com/?daddr=\(e)&dirflg=d")
    }
}
