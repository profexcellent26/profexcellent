/// Scheduled or active live session — extend when wiring student live APIs.
class LiveSessionModel {
  const LiveSessionModel({
    this.id,
    this.title,
    this.startsAt,
    this.isLive,
  });

  final String? id;
  final String? title;
  final DateTime? startsAt;
  final bool? isLive;
}
