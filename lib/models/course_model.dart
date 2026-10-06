class Lesson {
  final String title;
  final int minutes;
  final String videoUrl;
  const Lesson(this.title, this.minutes, {this.videoUrl = sampleVideo});
  factory Lesson.fromJson(Map<String, dynamic> j) =>
      Lesson(j["title"], j["minutes"], videoUrl: j["videoUrl"] ?? sampleVideo);
}

class Course {
  final String id,
      title,
      category,
      level,
      teacher,
      role,
      bio,
      image,
      description,
      project;
  final String? sourceUrl,
      sourceName,
      sourceFact,
      offlineNote,
      durationLabel,
      mediaAttribution,
      mediaSourceUrl,
      mediaLicenseUrl;
  final List<String> providerSyllabus;
  final int students;
  final double rating;
  final List<Lesson> lessons;
  const Course({
    required this.id,
    required this.title,
    required this.category,
    required this.level,
    required this.teacher,
    required this.role,
    required this.bio,
    required this.image,
    required this.description,
    required this.project,
    required this.students,
    required this.rating,
    required this.lessons,
    this.sourceUrl,
    this.sourceName,
    this.sourceFact,
    this.offlineNote,
    this.durationLabel,
    this.mediaAttribution,
    this.mediaSourceUrl,
    this.mediaLicenseUrl,
    this.providerSyllabus = const [],
  });
  factory Course.fromJson(Map<String, dynamic> j) => Course(
    id: j['id'],
    title: j['title'],
    category: j['category'],
    level: j['level'],
    teacher: j['teacher'],
    role: j['role'],
    bio: j['bio'],
    image: j['image'],
    description: j['description'],
    project: j['project'],
    students: j['students'] ?? 0,
    rating: (j['rating'] as num? ?? 0).toDouble(),
    lessons: (j['lessons'] as List)
        .map((l) => Lesson.fromJson(Map<String, dynamic>.from(l)))
        .toList(),
    sourceUrl: j['sourceUrl'],
    sourceName: j['sourceName'],
    sourceFact: j['sourceFact'],
    offlineNote: j['offlineNote'],
    durationLabel: j['durationLabel'],
    mediaAttribution: j['mediaAttribution'],
    mediaSourceUrl: j['mediaSourceUrl'],
    mediaLicenseUrl: j['mediaLicenseUrl'],
    providerSyllabus: (j['providerSyllabus'] as List? ?? []).cast<String>(),
  );
  bool get isExternal => sourceUrl != null;
  int get minutes => lessons.fold(0, (sum, lesson) => sum + lesson.minutes);
  String get duration =>
      durationLabel ??
      (minutes >= 60 ? '${minutes ~/ 60}h ${minutes % 60}m' : '${minutes}m');
}

const sampleVideo =
    'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4';
