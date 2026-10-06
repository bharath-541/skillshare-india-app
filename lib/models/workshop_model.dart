class Workshop {
  final String id, title, teacher, category, image;
  final DateTime date;
  final String? meetingUrl;
  final int minutes, seats;
  const Workshop({
    required this.id,
    required this.title,
    required this.teacher,
    required this.category,
    required this.image,
    required this.date,
    this.meetingUrl,
    this.minutes = 60,
    this.seats = 30,
  });
  factory Workshop.fromJson(Map<String, dynamic> j) => Workshop(
    id: j['id'],
    title: j['title'],
    teacher: j['teacher'],
    category: j['category'],
    image: j['image'],
    date: DateTime.parse(j['date']),
    minutes: j['minutes'],
    seats: j['seats'],
    meetingUrl: j['meetingUrl'],
  );
}
