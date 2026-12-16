import 'model_utils.dart';

/// job_applications/{id}
class JobApplication {
  final String id;
  final String uid;
  final String jobId;
  final String status; // opened | applied
  final DateTime? timestamp;

  const JobApplication({
    this.id = '',
    required this.uid,
    required this.jobId,
    this.status = 'opened',
    this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'jobId': jobId,
        'status': status,
        'timestamp': toTs(timestamp),
      };

  factory JobApplication.fromMap(Map<String, dynamic> m, String id) =>
      JobApplication(
        id: id,
        uid: (m['uid'] ?? '').toString(),
        jobId: (m['jobId'] ?? '').toString(),
        status: (m['status'] ?? 'opened').toString(),
        timestamp: toDate(m['timestamp']),
      );

  JobApplication copyWith({String? status, DateTime? timestamp}) => JobApplication(
        id: id,
        uid: uid,
        jobId: jobId,
        status: status ?? this.status,
        timestamp: timestamp ?? this.timestamp,
      );
}
