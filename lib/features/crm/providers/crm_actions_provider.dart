import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lisco_scanner/core/utils/card_parser.dart';
import 'package:lisco_scanner/features/card_review/providers/card_review_provider.dart';
import 'package:lisco_scanner/features/crm/data/frappe_api_service.dart';
import 'package:lisco_scanner/features/crm/data/offline_queue.dart';
import 'package:lisco_scanner/features/crm/models/frappe_contact.dart';
import 'package:lisco_scanner/features/crm/models/frappe_lead.dart';
import 'package:lisco_scanner/features/crm/providers/crm_provider.dart';
import 'package:uuid/uuid.dart';

enum CrmSaveType { lead, contact }

class SaveResult {
  final bool success;
  final String? recordName;
  final DuplicateMatch? duplicate;
  final String? error;

  const SaveResult({
    required this.success,
    required this.recordName,
    required this.duplicate,
    required this.error,
  });

  static SaveResult ok(String name) => SaveResult(success: true, recordName: name, duplicate: null, error: null);
  static SaveResult dup(DuplicateMatch d) =>
      SaveResult(success: false, recordName: null, duplicate: d, error: null);
  static SaveResult fail(String e) => SaveResult(success: false, recordName: null, duplicate: null, error: e);
}

class CrmActions {
  CrmActions(this._ref);
  final Ref _ref;
  final _queue = OfflineQueueStore();

  Future<SaveResult> saveToCrm({
    required CrmSaveType type,
    required bool forceCreate,
  }) async {
    final review = _ref.read(cardReviewProvider);
    final extracted = review.extracted;
    if (extracted == null) return SaveResult.fail('No extracted data');

    final overrides = review.overrides;
    String getV(String label, String fallback) =>
        (overrides[label] ?? fallback).trim();

    final front = review.frontImage;
    final back = review.backImage;
    final api = _ref.read(frappeApiServiceProvider);

    String? frontUrl;
    String? backUrl;
    try {
      if (front != null) {
        frontUrl = (await api.uploadFile(file: front, filename: 'card_front.jpg')).fileUrl;
      }
      if (back != null) {
        backUrl = (await api.uploadFile(file: back, filename: 'card_back.jpg')).fileUrl;
      }
    } catch (e) {
      // Upload failures should not block record creation entirely; proceed without images.
    }

    final fullName = getV('Full name', extracted.fullName.value ?? '');
    final jobTitle = getV('Job title', extracted.jobTitle.value ?? '');
    final company = getV('Company', extracted.company.value ?? '');
    final email = getV('Email', extracted.email.value ?? '');
    final mobile = getV('Mobile phone', extracted.mobilePhone.value ?? '');
    final work = getV('Work phone', extracted.workPhone.value ?? '');
    final website = getV('Website', extracted.website.value ?? '');
    final linkedin = getV('LinkedIn', extracted.linkedin.value ?? '');
    final city = getV('City', extracted.city.value ?? '');
    final state = getV('State', extracted.state.value ?? '');
    final country = getV('Country', extracted.country.value ?? '');

    try {
      if (type == CrmSaveType.lead) {
        if (!forceCreate) {
          final dup = await api.checkDuplicateLead(email: email, mobile: mobile, name: fullName);
          if (dup != null) return SaveResult.dup(dup);
        }

        final payload = FrappeLeadPayload(
          leadName: fullName.isEmpty ? null : fullName,
          jobTitle: jobTitle.isEmpty ? null : jobTitle,
          organization: company.isEmpty ? null : company,
          email: email.isEmpty ? null : email,
          mobileNo: mobile.isEmpty ? null : mobile,
          phone: work.isEmpty ? null : work,
          website: website.isEmpty ? null : website,
          city: city.isEmpty ? null : city,
          state: state.isEmpty ? null : state,
          country: country.isEmpty ? null : country,
          customLinkedin: linkedin.isEmpty ? null : linkedin,
          customCardFrontImage: frontUrl,
          customCardBackImage: backUrl,
        ).toJson();

        final name = await api.createLead(payload);
        return SaveResult.ok(name);
      } else {
        final split = CardParser.splitName(fullName);
        final firstName = split['first_name'] ?? '';
        final lastName = split['last_name'] ?? '';

        if (!forceCreate) {
          final dup = await api.checkDuplicateContact(
            email: email,
            mobile: mobile,
            firstName: firstName,
          );
          if (dup != null) return SaveResult.dup(dup);
        }

        final payload = FrappeContactPayload(
          firstName: firstName.isEmpty ? null : firstName,
          lastName: lastName.isEmpty ? null : lastName,
          designation: jobTitle.isEmpty ? null : jobTitle,
          companyName: company.isEmpty ? null : company,
          email: email.isEmpty ? null : email,
          mobilePhone: mobile.isEmpty ? null : mobile,
          workPhone: work.isEmpty ? null : work,
          website: website.isEmpty ? null : website,
          city: city.isEmpty ? null : city,
          state: state.isEmpty ? null : state,
          country: country.isEmpty ? null : country,
          customLinkedin: linkedin.isEmpty ? null : linkedin,
          customCardFrontImage: frontUrl,
          customCardBackImage: backUrl,
        ).toJson();

        final name = await api.createContact(payload);
        return SaveResult.ok(name);
      }
    } catch (e) {
      // Persist for manual retry.
      try {
        final existing = await _queue.load();
        final item = OfflineQueueItem(
          id: const Uuid().v4(),
          saveType: type == CrmSaveType.lead ? 'lead' : 'contact',
          forceCreate: forceCreate,
          payload: {
            'lead': type == CrmSaveType.lead,
            'contact': type == CrmSaveType.contact,
            'data': (type == CrmSaveType.lead)
                ? FrappeLeadPayload(
                    leadName: fullName.isEmpty ? null : fullName,
                    jobTitle: jobTitle.isEmpty ? null : jobTitle,
                    organization: company.isEmpty ? null : company,
                    email: email.isEmpty ? null : email,
                    mobileNo: mobile.isEmpty ? null : mobile,
                    phone: work.isEmpty ? null : work,
                    website: website.isEmpty ? null : website,
                    city: city.isEmpty ? null : city,
                    state: state.isEmpty ? null : state,
                    country: country.isEmpty ? null : country,
                    customLinkedin: linkedin.isEmpty ? null : linkedin,
                    customCardFrontImage: frontUrl,
                    customCardBackImage: backUrl,
                  ).toJson()
                : FrappeContactPayload(
                    firstName: (CardParser.splitName(fullName)['first_name'] ?? '').trim().isEmpty
                        ? null
                        : (CardParser.splitName(fullName)['first_name'] ?? '').trim(),
                    lastName: (CardParser.splitName(fullName)['last_name'] ?? '').trim().isEmpty
                        ? null
                        : (CardParser.splitName(fullName)['last_name'] ?? '').trim(),
                    designation: jobTitle.isEmpty ? null : jobTitle,
                    companyName: company.isEmpty ? null : company,
                    email: email.isEmpty ? null : email,
                    mobilePhone: mobile.isEmpty ? null : mobile,
                    workPhone: work.isEmpty ? null : work,
                    website: website.isEmpty ? null : website,
                    city: city.isEmpty ? null : city,
                    state: state.isEmpty ? null : state,
                    country: country.isEmpty ? null : country,
                    customLinkedin: linkedin.isEmpty ? null : linkedin,
                    customCardFrontImage: frontUrl,
                    customCardBackImage: backUrl,
                  ).toJson(),
          },
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        );
        await _queue.save([...existing, item]);
      } catch (_) {}
      return SaveResult.fail('$e');
    }
  }

  Future<int> syncQueue() async {
    final api = _ref.read(frappeApiServiceProvider);
    final items = await _queue.load();
    if (items.isEmpty) return 0;

    final remaining = <OfflineQueueItem>[];
    int synced = 0;

    for (final item in items) {
      try {
        final data = (item.payload['data'] as Map).cast<String, dynamic>();
        if (item.saveType == 'lead') {
          await api.createLead(data);
        } else {
          await api.createContact(data);
        }
        synced++;
      } catch (_) {
        remaining.add(item);
      }
    }

    await _queue.save(remaining);
    return synced;
  }
}

final crmActionsProvider = Provider<CrmActions>((ref) => CrmActions(ref));

