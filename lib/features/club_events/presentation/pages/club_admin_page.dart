class ClubEvent {
  final String? posterPath;
  final String? posterBase64;
  final String eventName;
  final String organisingClub;
  final DateTime eventDate;
  final String registerUrl;

  ClubEvent({
    this.posterPath,
    this.posterBase64,
    required this.eventName,
    required this.organisingClub,
    required this.eventDate,
    required this.registerUrl,
  });

  
  Map<String, dynamic> toJson() {
    return {
      'poster_image': posterBase64 ?? posterPath ?? '',
      'event_name': eventName,
      'organising_club': organisingClub,
      'event_date': eventDate.toIso8601String().split('T').first, // YYYY-MM-DD
      'register_url': registerUrl,
    };
  }
}
