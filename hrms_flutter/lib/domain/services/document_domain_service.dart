class DocumentDomainService {
  const DocumentDomainService();

  String computeStatus(DateTime? expires, DateTime now) {
    if (expires == null) return 'Valid';
    if (expires.isBefore(DateTime(now.year, now.month, now.day))) {
      return 'Expired';
    }
    if (expires.difference(now).inDays <= 60) {
      return 'Expiring';
    }
    return 'Valid';
  }
}
