class Project {
  final String id, title, author, courseId, description, image;
  final bool uploaded, mine;
  final List<String> comments;
  int likes;
  bool liked;
  Project({
    required this.id,
    required this.title,
    required this.author,
    required this.courseId,
    required this.description,
    required this.image,
    this.uploaded = false,
    this.mine = true,
    List<String>? comments,
    this.likes = 0,
    this.liked = false,
  }) : comments = comments ?? [];
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'author': author,
    'courseId': courseId,
    'description': description,
    'image': image,
    'uploaded': uploaded,
    'mine': mine,
    'comments': comments,
    'likes': likes,
    'liked': liked,
  };
  factory Project.fromJson(Map<String, dynamic> j) => Project(
    id: j['id'],
    title: j['title'],
    author: j['author'],
    courseId: j['courseId'],
    description: j['description'],
    image: j['image'],
    uploaded: j['uploaded'] ?? false,
    mine: j['mine'] ?? j['author'] == 'You',
    comments: List<String>.from(j['comments'] ?? []),
    likes: j['likes'] ?? 0,
    liked: j['liked'] ?? false,
  );
}
