typedef Json = Map<String, dynamic>;

int _sen(Object? value) {
  if (value is! String || !RegExp(r'^-?\d+\.\d{2}$').hasMatch(value)) {
    throw const FormatException('Invalid amount');
  }
  return int.parse(value.replaceFirst('.', ''));
}

DateTime? _date(String? value) => value == null ? null : DateTime.parse(value);

class Campaign {
  Campaign.fromJson(Json json)
    : id = json['id'] as int,
      title = json['title'] as String,
      slug = json['slug'] as String,
      description = json['description'] as String,
      imageUrl = json['image_url'] as String?,
      targetSen = _sen(json['target_amount']),
      currentSen = _sen(json['current_amount']),
      progressPercent = json['progress_percent'] as num,
      acceptsDonations = json['accepts_donations'] as bool,
      status = json['status'] as String,
      startsAt = _date(json['starts_at'] as String?),
      endsAt = _date(json['ends_at'] as String?);

  final int id, targetSen, currentSen;
  final String title, slug, description, status;
  final String? imageUrl;
  final num progressPercent;
  final bool acceptsDonations;
  final DateTime? startsAt, endsAt;
}

class CampaignDetail {
  CampaignDetail.fromJson(Json json)
    : campaign = Campaign.fromJson(json),
      recentDonors = (json['recent_donors'] as List)
          .map((entry) => DonorEntry.fromJson(entry as Json))
          .toList(growable: false);

  final Campaign campaign;
  final List<DonorEntry> recentDonors;
}

class DonorEntry {
  DonorEntry.fromJson(Json json)
    : displayName = json['display_name'] as String,
      amountSen = _sen(json['amount']),
      message = json['message'] as String,
      verifiedAt = _date(json['verified_at'] as String?);

  final String displayName, message;
  final int amountSen;
  final DateTime? verifiedAt;
}

enum DonationStatus {
  pending('PENDING', 'Menunggu verifikasi'),
  approved('APPROVED', 'Disetujui'),
  rejected('REJECTED', 'Ditolak');

  const DonationStatus(this.code, this.label);
  final String code, label;

  static DonationStatus parse(String code) => values.firstWhere(
    (status) => status.code == code,
    orElse: () => throw const FormatException('Invalid donation status'),
  );
}

class DonationReceipt {
  DonationReceipt.fromJson(Json json)
    : id = json['id'] as String,
      campaignId = json['campaign'] as int,
      amountSen = _sen(json['amount']),
      message = json['message'] as String,
      isAnonymous = json['is_anonymous'] as bool,
      hasProof = json['has_proof'] as bool,
      status = DonationStatus.parse(json['status'] as String),
      createdAt = DateTime.parse(json['created_at'] as String);

  final String id, message;
  final int campaignId, amountSen;
  final bool isAnonymous, hasProof;
  final DonationStatus status;
  final DateTime createdAt;
}

class DonationHistoryEntry {
  DonationHistoryEntry.fromJson(Json json)
    : donation = DonationReceipt.fromJson(json),
      campaignTitle = json['campaign_title'] as String,
      campaignSlug = json['campaign_slug'] as String,
      rejectionReason = json['rejection_reason'] as String,
      verifiedAt = _date(json['verified_at'] as String?);

  final DonationReceipt donation;
  final String campaignTitle, campaignSlug, rejectionReason;
  final DateTime? verifiedAt;
}
