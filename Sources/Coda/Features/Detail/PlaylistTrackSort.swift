import Foundation
import SwiftUI

enum PlaylistTrackSort: String, CaseIterable {
    case custom = "自定义顺序"
    case addedNewestFirst = "添加时间（由新到旧）"
    case addedOldestFirst = "添加时间（由旧到新）"
    case songName = "歌曲名"
    case albumName = "专辑名"
    case artistName = "歌手名"

    func sorted(_ tracks: [Track]) -> [Track] {
        // The liked playlist is supplied in newest-addition order. Preserve
        // that order or reverse it; song IDs are unrelated to addition time.
        let name: (Track) -> String
        switch self {
        // The saved order is applied by PlaylistContent, which knows the playlist.
        case .custom, .addedNewestFirst: return tracks
        case .addedOldestFirst: return Array(tracks.reversed())
        case .songName: name = { $0.name }
        case .albumName: name = { $0.album.name }
        case .artistName: name = { $0.artistNames }
        }
        let entries = tracks.enumerated().map { (index: $0.offset, track: $0.element, name: name($0.element)) }
        return entries.sorted {
            let comparison = $0.name.localizedStandardCompare($1.name)
            return comparison == .orderedSame ? $0.index < $1.index : comparison == .orderedAscending
        }.map(\.track)
    }
}

/// Per-playlist song order kept on this device only.
enum PlaylistCustomOrder {
    private static func key(_ playlistID: Int) -> String { "playlistCustomOrder.\(playlistID)" }

    static func load(_ playlistID: Int) -> [Int]? {
        UserDefaults.standard.array(forKey: key(playlistID)) as? [Int]
    }

    static func save(_ ids: [Int], for playlistID: Int) {
        UserDefaults.standard.set(ids, forKey: key(playlistID))
    }

    /// Songs without a saved position (newly added) stay on top.
    static func apply(_ ids: [Int], to tracks: [Track]) -> [Track] {
        let rank = Dictionary(ids.enumerated().map { ($0.element, $0.offset) }, uniquingKeysWith: { first, _ in first })
        return tracks.enumerated().sorted {
            let a = rank[$0.element.id] ?? -1, b = rank[$1.element.id] ?? -1
            return a == b ? $0.offset < $1.offset : a < b
        }.map(\.element)
    }
}

struct PlaylistReorderView: View {
    @State var tracks: [Track]
    let onSave: ([Track]) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(tracks, id: \.id) { track in
                    VStack(alignment: .leading) {
                        Text(track.name).lineLimit(1)
                        Text(track.artistNames).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                .onMove { tracks.move(fromOffsets: $0, toOffset: $1) }
            }
            #if os(iOS)
            .environment(\.editMode, .constant(.active))
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .navigationTitle("调整顺序")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { onSave(tracks); dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 520)
        #endif
    }
}
