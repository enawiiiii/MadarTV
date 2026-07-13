import SwiftUI

struct FavoritesView: View {
    @EnvironmentObject private var catalog: CatalogStore

    var body: some View {
        Group {
            if catalog.favorites.isEmpty {
                VStack(spacing: 14) {
                    Image(systemName: "star")
                        .font(.system(size: 44))
                        .foregroundColor(Color.madarAccent)
                    Text("لا توجد مفضلة").font(.title3.weight(.bold))
                    Text("اضغط النجمة بجانب أي قناة لتظهر هنا.")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(catalog.favorites) { favorite in
                        Button {
                            catalog.playFavorite(favorite)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "star.fill")
                                    .foregroundColor(Color.madarLime)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(favorite.channel.name)
                                        .font(.body.weight(.semibold))
                                        .foregroundColor(.white)
                                    Text("\(favorite.source.name) • \(favorite.category.categoryName)")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Image(systemName: "play.circle.fill")
                                    .foregroundColor(Color.madarAccent)
                            }
                            .padding(.vertical, 7)
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.madarBackground)
                    }
                    .onDelete { offsets in
                        for index in offsets.sorted(by: >) {
                            catalog.removeFavorite(catalog.favorites[index])
                        }
                    }

                    RightsFooter().listRowBackground(Color.madarBackground)
                }
                .listStyle(PlainListStyle())
            }
        }
        .background(Color.madarBackground)
        .navigationTitle("المفضلة")
    }
}
