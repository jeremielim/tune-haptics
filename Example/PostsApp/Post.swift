import Foundation

struct Post: Identifiable {
    let id = UUID()
    let author: String
    let text: String
    var likes: Int
    var isLiked = false
    var isSaved = false
}

extension Post {
    static let samples: [Post] = [
        Post(author: "Mina", text: "First sunny day in weeks.", likes: 12),
        Post(author: "Theo", text: "New keyboard. It clicks.", likes: 4),
        Post(author: "Ada", text: "Made bread. It is mostly a brick.", likes: 31),
    ]
}
