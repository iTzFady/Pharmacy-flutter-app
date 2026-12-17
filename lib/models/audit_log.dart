import 'package:cloud_firestore/cloud_firestore.dart';

class AuditLog {
  final String id;
  final String action;
  final String entityId;
  final String entityName;
  final String details;
  final String userEmail;
  final DateTime? createdAt;

  const AuditLog({
    this.id = '',
    required this.action,
    this.entityId = '',
    this.entityName = '',
    this.details = '',
    this.userEmail = '',
    this.createdAt,
  });

  String get actionLabel {
    switch (action) {
      case 'add':
        return 'إضافة دواء';
      case 'update':
        return 'تعديل دواء';
      case 'delete':
        return 'حذف دواء';
      case 'dispense':
        return 'صرف دواء';
      case 'return':
        return 'مرتجع صرف';
      case 'adjust':
        return 'تسوية مخزون';
      case 'import':
        return 'استيراد أدوية';
      default:
        return action;
    }
  }

  factory AuditLog.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? <String, dynamic>{};
    return AuditLog.fromMap(data, id: snapshot.id);
  }

  factory AuditLog.fromMap(Map<String, dynamic> json, {String id = ''}) {
    final rawDate = json['Created At'];
    DateTime? created;
    if (rawDate is Timestamp) {
      created = rawDate.toDate();
    } else if (rawDate != null) {
      created = DateTime.tryParse(rawDate.toString());
    }
    return AuditLog(
      id: id,
      action: (json['Action'] ?? '').toString().trim(),
      entityId: (json['Entity Id'] ?? '').toString().trim(),
      entityName: (json['Entity Name'] ?? '').toString().trim(),
      details: (json['Details'] ?? '').toString().trim(),
      userEmail: (json['User Email'] ?? '').toString().trim(),
      createdAt: created,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'Action': action,
      'Entity Id': entityId,
      'Entity Name': entityName,
      'Details': details,
      'User Email': userEmail,
      'Created At': Timestamp.fromDate(createdAt ?? DateTime.now()),
    };
  }
}
