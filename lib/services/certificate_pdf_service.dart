import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

enum CertificateTemplateKind {
  barangayClearance,
  indigency,
  residency,
  attestation,
  centenarianHealth,
  comelec,
  businessPermit,
  goodMoral,
  firstTimeJobSeeker,
  cohabitation,
  guardianship,
  nonResidency,
  cedulaEndorsement,
}

class CertificateTemplateSpec {
  final CertificateTemplateKind kind;
  final String? formCode;
  final String title;
  final String salutation;
  final String defaultBodyText;
  final bool hasApplicantSignatureLine;
  final bool printApplicantNameAboveSignature;
  final String signatureCaption;
  final String controlLabel;
  final bool includeHealthWorkerSignatory;
  final bool secretaryAsWitness;

  const CertificateTemplateSpec({
    required this.kind,
    this.formCode,
    required this.title,
    required this.salutation,
    required this.defaultBodyText,
    required this.hasApplicantSignatureLine,
    required this.printApplicantNameAboveSignature,
    required this.signatureCaption,
    this.controlLabel = 'BC Control No.',
    this.includeHealthWorkerSignatory = false,
    this.secretaryAsWitness = false,
  });
}

class CertificatePdfService {
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static String _ordinalDay(int day) {
    if (day >= 11 && day <= 13) return '${day}th';
    switch (day % 10) {
      case 1:
        return '${day}st';
      case 2:
        return '${day}nd';
      case 3:
        return '${day}rd';
      default:
        return '${day}th';
    }
  }

  static Future<pw.MemoryImage?> _tryLoadAsset(String path) async {
    try {
      final data = await rootBundle.load(path);
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  static CertificateTemplateKind resolveKind(String certificateType) {
    final n = certificateType.trim().toLowerCase();
    if (n.contains('indigency')) return CertificateTemplateKind.indigency;
    if (n.contains('attestation')) return CertificateTemplateKind.attestation;
    if (n.contains('centenarian') || n.contains('health')) {
      return CertificateTemplateKind.centenarianHealth;
    }
    if (n.contains('comelec')) return CertificateTemplateKind.comelec;
    if (n.contains('business')) return CertificateTemplateKind.businessPermit;
    if (n.contains('good moral') || n.contains('moral')) {
      return CertificateTemplateKind.goodMoral;
    }
    if (n.contains('first-time') ||
        n.contains('first time') ||
        n.contains('job seeker') ||
        n.contains('jobseeker') ||
        n.contains('11261')) {
      return CertificateTemplateKind.firstTimeJobSeeker;
    }
    if (n.contains('cohabitation')) return CertificateTemplateKind.cohabitation;
    if (n.contains('guardianship') || n.contains('guardian')) {
      return CertificateTemplateKind.guardianship;
    }
    if (n.contains('non-residency') ||
        n.contains('non residency') ||
        n.contains('nonresidency')) {
      return CertificateTemplateKind.nonResidency;
    }
    if (n.contains('sedula') || n.contains('cedula') || n.contains('ctc')) {
      return CertificateTemplateKind.cedulaEndorsement;
    }
    if (n.contains('residency') || n == 'barangay certificate') {
      return CertificateTemplateKind.residency;
    }
    return CertificateTemplateKind.barangayClearance;
  }

  static String _val(
    Map<String, dynamic> details,
    String key,
    String fallback, {
    bool upper = false,
  }) {
    final raw = (details[key] ?? '').toString().trim();
    if (raw.isEmpty) return fallback;
    return upper ? raw.toUpperCase() : raw;
  }

  static CertificateTemplateSpec buildSpec({
    required String certificateType,
    required String requesterName,
    required String requesterAddress,
    required String purpose,
    Map<String, dynamic> details = const {},
    DateTime? issuedDate,
  }) {
    final date = issuedDate ?? DateTime.now();
    final dayStr = _ordinalDay(date.day);
    final monthStr = _months[date.month - 1];
    final yearStr = '${date.year}';

    final cleanName = requesterName.trim().toUpperCase();
    final cleanAddr = requesterAddress.trim().isEmpty
        ? 'Poblacion II-B, City of Imus, Cavite'
        : requesterAddress.trim();
    final cleanPurpose =
        purpose.trim().isEmpty ? 'Local Employment' : purpose.trim();

    final kind = resolveKind(certificateType);

    switch (kind) {
      case CertificateTemplateKind.indigency:
        return CertificateTemplateSpec(
          kind: kind,
          title: 'BARANGAY CERTIFICATE OF INDIGENCY',
          salutation: 'TO WHOM IT MAY CONCERN:',
          hasApplicantSignatureLine: false,
          printApplicantNameAboveSignature: false,
          signatureCaption: '',
          defaultBodyText:
              'THIS IS TO CERTIFY the $cleanName, legal age, and a Filipino Citizen, is a bona fide resident $cleanAddr, and is one of the INDIGENT fellows in our community.\n\n'
              'This CERTIFICATION is being issued upon the request of the above named person for requirements for $cleanPurpose.\n\n'
              'DONE AND ISSUED this $dayStr day of $monthStr, $yearStr at the office of the Barangay Poblacion II-B, City of Imus, Cavite.',
        );

      case CertificateTemplateKind.residency:
        final sinceStr = _val(details, 'residency_since', '2021');
        return CertificateTemplateSpec(
          kind: kind,
          title: 'BARANGAY CERTIFICATE',
          salutation: 'To Whom It May Concern:',
          hasApplicantSignatureLine: true,
          printApplicantNameAboveSignature: true,
          signatureCaption: 'Signature/Right Thumbmark',
          defaultBodyText:
              'THIS IS TO CERTIFY THAT $cleanName, legal age, Filipino Citizen, whose specimen signature appears below, with postal address at $cleanAddr, is resident of this Barangay Poblacion II-B, City of Imus, Cavite.\n\n'
              'Based on records of this office, he/she has been residing at Barangay Poblacion II-B, Imus City, Cavite, since $sinceStr up to the present.\n\n'
              'This CERTIFICATION is being issued upon the request of the above named person for requirements for $cleanPurpose\n\n'
              'Issued this $dayStr day of $monthStr, $yearStr, at the office of the Barangay Poblacion II-B, City of Imus, Cavite.',
        );

      case CertificateTemplateKind.attestation:
        final age = _val(details, 'age', '[Age]');
        final occupation = _val(details, 'occupation', '[Occupation]');
        final income = _val(details, 'monthly_income', '[Monthly Income]');
        return CertificateTemplateSpec(
          kind: kind,
          title: 'CERTIFICATE OF ATTESTATION',
          salutation: 'To Whom It May Concern:',
          hasApplicantSignatureLine: true,
          printApplicantNameAboveSignature: false,
          signatureCaption: 'Signature/Right Thumb mark',
          defaultBodyText:
              'This is to certify that $cleanName, $age years old, residing at $cleanAddr. He/she is a $occupation and has PHP $income monthly income.\n\n'
              'Based on the assessment and validation conducted by the undersigned, the above mentioned income remains insufficient to meet the family’s daily sustenance for particular and currently experiencing financial difficulties due to rising inflation.\n\n'
              'Issued this $dayStr day of $monthStr, $yearStr at the office of the Barangay Poblacion II-B, City of Imus, Cavite.',
        );

      case CertificateTemplateKind.centenarianHealth:
        final dob = _val(details, 'birthdate', '[Date of Birth]', upper: true);
        final age = _val(details, 'age', '[Age]');
        final rel = _val(details, 'relationship', '[Relationship]');
        final rep = _val(
          details,
          'representative_name',
          '[Representative Name]',
          upper: true,
        );
        return CertificateTemplateSpec(
          kind: kind,
          title: 'BARANGAY HEALTH CERTIFICATE',
          salutation: 'TO WHOM IT MAY CONCERN:',
          hasApplicantSignatureLine: true,
          printApplicantNameAboveSignature: true,
          signatureCaption: 'Grantee’s Name & Signature/Thumbmark',
          includeHealthWorkerSignatory: true,
          defaultBodyText:
              'This is to certify that, $cleanName is a bonafide resident of this Barangay and is known to have bed ridden.\n\n'
              'This Certification is issued upon the request of his/her $rel, $rep for the Cash Gift Distribution under Expanded Centenarian Act Program of National Commission of Senior Citizens.\n\n'
              'Name of Grantee: $cleanName\n'
              'Date of Birth: $dob\n'
              'Age: $age years old\n'
              'Complete Address: $cleanAddr\n\n'
              'Issued this $dayStr day of $monthStr, $yearStr at Barangay Poblacion II-B, Imus City Cavite.',
        );

      case CertificateTemplateKind.comelec:
        final dob = _val(details, 'birthdate', '[Date of Birth]', upper: true);
        final pob = _val(
          details,
          'place_of_birth',
          '[Place of Birth]',
          upper: true,
        );
        final gender = _val(details, 'gender', '[Gender]', upper: true);
        return CertificateTemplateSpec(
          kind: kind,
          title: 'BARANGAY CERTIFICATION',
          salutation: 'To Whom It May Concern:',
          hasApplicantSignatureLine: true,
          printApplicantNameAboveSignature: true,
          signatureCaption: 'Signature / Right Thumb Mark',
          defaultBodyText:
              'This is to certify that the person whose photo, signature/ right thumb mark appear herein is a bona fide resident of Barangay Poblacion II-B, City of Imus, Cavite. He/she is personally known to me to be a law abiding citizen and has a good moral character.\n\n'
              'FULL NAME : $cleanName\n'
              'ADDRESS : $cleanAddr\n'
              'DATE OF BIRTH : $dob\n'
              'PLACE OF BIRTH : $pob\n'
              'GENDER : $gender\n'
              'PURPOSE : ${cleanPurpose.toUpperCase()}\n\n'
              'Issued this $dayStr of $monthStr, $yearStr at the office of the Barangay Poblacion II-B, City of Imus, Cavite.',
        );

      case CertificateTemplateKind.businessPermit:
        final bizName = _val(
          details,
          'business_name',
          '[NAME OF BUSINESS]',
          upper: true,
        );
        final bizNature = _val(
          details,
          'business_nature',
          '[NATURE OF BUSINESS]',
        );
        final ctcNo = _val(details, 'ctc_number', '[CTC No.]');
        final ctcIssuedOn = _val(details, 'ctc_issued_on', '[Date Issued]');
        return CertificateTemplateSpec(
          kind: kind,
          title: 'BARANGAY CERTIFICATION',
          salutation: 'To Whom It May Concern:',
          hasApplicantSignatureLine: true,
          printApplicantNameAboveSignature: false,
          signatureCaption: 'THUMBMARK',
          controlLabel: 'BC-BE No.',
          defaultBodyText:
              'This is to certify $bizName owned and operated by $cleanName with business address located at $cleanAddr, after complying with the requirements prescribe by the Office, is hereby issued a BARANGAY CLEARANCE for the purpose of securing a Mayor’s permit in order to operate a $bizNature in accordance with the Barangay Revenue Ordinance 2008. However, the Barangay Clearance may be cancelled or revoked anytime if public safety and interest is so require.\n\n'
              'This Barangay Clearance is issued upon request of $cleanName.\n\n'
              'Issued this $dayStr day of $monthStr, $yearStr.\n\n'
              'CTC No.: $ctcNo | Issued on: $ctcIssuedOn | Issued at: City of Imus',
        );

      case CertificateTemplateKind.goodMoral:
        return CertificateTemplateSpec(
          kind: kind,
          title: 'BARANGAY CERTIFICATE',
          salutation: 'TO WHOM IT MAY CONCERN:',
          hasApplicantSignatureLine: true,
          printApplicantNameAboveSignature: false,
          signatureCaption: 'Signature/Right Thumb mark',
          defaultBodyText:
              'THIS IS TO CERTIFY that $cleanName, of legal age, Filipino and a permanent resident of $cleanAddr, is a person of good moral character and reputation in the community.\n\n'
              'FURTHER CERTIFIED that, to the best of my knowledge and based on records kept in this office, he/she has no derogatory record / no pending criminal case filed against him/her and has not been accused of any crime involving moral turpitude within the jurisdiction of this barangay.\n\n'
              'ISSUED $dayStr day of $monthStr, $yearStr at Barangay Poblacion II-B Imus, Cavite, upon the request of the interested party for $cleanPurpose.',
        );

      case CertificateTemplateKind.firstTimeJobSeeker:
        final yearsRes = _val(details, 'years_residing', '2');
        return CertificateTemplateSpec(
          kind: kind,
          formCode: 'RA 11261 Form 1',
          title:
              'BARANGAY CERTIFICATION\n(First Time Jobseekers Assistance Act-RA 11261)',
          salutation: '',
          hasApplicantSignatureLine: true,
          printApplicantNameAboveSignature: true,
          signatureCaption: 'Signature over Printed Name',
          secretaryAsWitness: true,
          defaultBodyText:
              'This is to certify that Mr./Ms. $cleanName, a resident of Barangay Poblacion II-B, City of Imus, Cavite for $yearsRes years, is a qualified availee of RA 11261 or the First Time Jobseekers Act of 2019.\n\n'
              'I further certify that the holder/bearer was informed of his/her rights, including the duties and responsibilities accorded by RA 11261 through the Oath of Undertaking he/she has signed and executed in the presence of our Barangay Official.\n\n'
              'Signed this $dayStr day of $monthStr, $yearStr in the City of Imus, Province of Cavite.\n\n'
              'This certification is valid only one (1) year from the issuance.',
        );

      case CertificateTemplateKind.guardianship:
        final minorName = _val(
          details,
          'minor_name',
          '[MINOR FULL NAME]',
          upper: true,
        );
        final minorAge = _val(details, 'minor_age', '[Age]');
        return CertificateTemplateSpec(
          kind: kind,
          title: 'BARANGAY CERTIFICATE',
          salutation: 'To Whom It May Concern:',
          hasApplicantSignatureLine: true,
          printApplicantNameAboveSignature: false,
          signatureCaption: 'Signature/Right Thumb mark',
          defaultBodyText:
              'This is to certify that $cleanName, legal age, is a bona fide resident of this barangay with postal $cleanAddr.\n\n'
              'This is to certify further that the above mentioned is the guardian of the minor/s below:\n\n'
              '$minorName - $minorAge years old\n\n'
              'This CERTIFICATION is being issued upon the request of the above named person as supporting documents/requirements for Guardianship\n\n'
              'Issued this $dayStr day of $monthStr, $yearStr at the office of the Barangay Poblacion II-B, City of Imus, Cavite.',
        );

      case CertificateTemplateKind.nonResidency:
        return CertificateTemplateSpec(
          kind: kind,
          title: 'BARANGAY CERTIFICATE',
          salutation: 'To Whom It May Concern:',
          hasApplicantSignatureLine: true,
          printApplicantNameAboveSignature: false,
          signatureCaption: 'Signature/Right Thumb mark',
          defaultBodyText:
              'This is to certify that a record clearance/certification of the following name listed below has been requested from this office:\n\n'
              '$cleanName\n\n'
              'As per record check; above name is not residing at Barangay Poblacion II-B.\n\n'
              'This CERTIFICATION is being issued for whatever legal purpose it may serve.\n\n'
              'Issued this $dayStr day of $monthStr, $yearStr, at the office of the Barangay Poblacion II-B, City of Imus, Cavite.',
        );

      case CertificateTemplateKind.cohabitation:
        final partnerName = _val(
          details,
          'partner_name',
          '[PARTNER FULL NAME]',
          upper: true,
        );
        final sinceYear = _val(details, 'cohabitation_since', '[YEAR STARTED]');
        return CertificateTemplateSpec(
          kind: kind,
          title: 'CERTIFICATE OF COHABITATION',
          salutation: 'TO WHOM IT MAY CONCERN:',
          hasApplicantSignatureLine: true,
          printApplicantNameAboveSignature: false,
          signatureCaption: 'Signature/Right Thumbmark',
          defaultBodyText:
              'THIS IS TO CERTIFY that $cleanName, of legal age, Filipino citizen, and $partnerName, of legal age, Filipino citizen, both bona fide residents of $cleanAddr, have been living together as common-law partners / husband and wife without the benefit of marriage since $sinceYear up to the present.\n\n'
              'This CERTIFICATION is being issued upon the request of the above-named person for $cleanPurpose.\n\n'
              'Issued this $dayStr day of $monthStr, $yearStr at the office of the Barangay Poblacion II-B, City of Imus, Cavite.',
        );

      case CertificateTemplateKind.cedulaEndorsement:
        return CertificateTemplateSpec(
          kind: kind,
          title:
              'BARANGAY ENDORSEMENT FOR COMMUNITY TAX CERTIFICATE (CEDULA)',
          salutation: 'TO WHOM IT MAY CONCERN:',
          hasApplicantSignatureLine: true,
          printApplicantNameAboveSignature: false,
          signatureCaption: 'Signature/Right Thumbmark',
          defaultBodyText:
              'THIS IS TO CERTIFY that $cleanName, of legal age, Filipino citizen, is a bona fide resident of $cleanAddr, and is hereby endorsed to the Office of the City Treasurer, City of Imus, Cavite for the issuance of his/her Community Tax Certificate (Cedula) for the current year.\n\n'
              'This ENDORSEMENT is issued upon the request of the above-named resident for $cleanPurpose.\n\n'
              'Issued this $dayStr day of $monthStr, $yearStr at the office of the Barangay Poblacion II-B, City of Imus, Cavite.',
        );

      case CertificateTemplateKind.barangayClearance:
        return CertificateTemplateSpec(
          kind: kind,
          title: 'BARANGAY CLEARANCE',
          salutation: 'To Whom It May Concern:',
          hasApplicantSignatureLine: true,
          printApplicantNameAboveSignature: false,
          signatureCaption: 'Signature/Right Thumb mark',
          defaultBodyText:
              'This is to certify that $cleanName, legal age, is a bona fide resident of this barangay with postal $cleanAddr.\n\n'
              'He/she is personally known to me to be a law abiding citizen and has a good moral character. Records of this barangay has shown that he/she has not committed nor been involved in any kind of unlawful activities in this barangay.\n\n'
              'This CERTIFICATION is being issued upon the request of the above named person as supporting documents/requirements for $cleanPurpose.\n\n'
              'Issued this $dayStr day of $monthStr, $yearStr at the office of the Barangay Poblacion II-B, City of Imus, Cavite.',
        );
    }
  }

  static Future<Uint8List> buildCertificatePdf({
    required String certificateType,
    required String requesterName,
    required String requesterAddress,
    required String purpose,
    required String controlNumber,
    Map<String, dynamic> details = const {},
    String? punongBarangay,
    String? barangaySecretary,
    String? healthWorker,
    DateTime? issuedDate,
    String? editedBodyText,
  }) async {
    pw.Document.debug = false;

    final spec = buildSpec(
      certificateType: certificateType,
      requesterName: requesterName,
      requesterAddress: requesterAddress,
      purpose: purpose,
      details: details,
      issuedDate: issuedDate,
    );

    final bodySource =
        (editedBodyText != null && editedBodyText.trim().isNotEmpty)
            ? editedBodyText.trim()
            : spec.defaultBodyText;

    final cleanName = requesterName.trim().toUpperCase();
    final cleanCtrl =
        controlNumber.trim().isEmpty ? 'POB2B-2026-0001' : controlNumber.trim();

    final pob2bLogo = await _tryLoadAsset('assets/images/pob2blogo.png');

    const bodyStyle = pw.TextStyle(fontSize: 11, lineSpacing: 4.0);
    final paragraphs = bodySource
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();

    pw.Widget buildParagraph(String para) {
      if (cleanName.isNotEmpty && para.contains(cleanName)) {
        final parts = para.split(cleanName);
        final spans = <pw.InlineSpan>[];
        for (int i = 0; i < parts.length; i++) {
          if (parts[i].isNotEmpty) {
            spans.add(pw.TextSpan(text: parts[i]));
          }
          if (i < parts.length - 1) {
            spans.add(
              pw.TextSpan(
                text: cleanName,
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            );
          }
        }
        return pw.RichText(
          textAlign: pw.TextAlign.justify,
          text: pw.TextSpan(style: bodyStyle, children: spans),
        );
      }
      return pw.Text(
        para,
        style: bodyStyle,
        textAlign: pw.TextAlign.justify,
      );
    }

    final captainName =
        (punongBarangay != null && punongBarangay.trim().isNotEmpty)
            ? punongBarangay.trim().toUpperCase()
            : 'HON. FERDINAND T. RAVELO';

    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(48, 30, 48, 32),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text(
                'OFFICE OF THE PUNONG BARANGAY',
                style: pw.TextStyle(
                  fontSize: 9.5,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#0F2A56'),
                ),
              ),
            ),
            pw.SizedBox(height: 6),

            // Shared Barangay Poblacion II-B Header
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (pob2bLogo != null)
                  pw.Container(
                    width: 66,
                    height: 66,
                    margin: const pw.EdgeInsets.only(right: 12),
                    child: pw.Image(pob2bLogo, fit: pw.BoxFit.contain),
                  ),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        'Republic of the Philippines',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                      pw.Text(
                        'Province of Cavite',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                      pw.Text(
                        'City of Imus',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                      pw.Text(
                        'BARANGAY POBLACION II-B',
                        style: pw.TextStyle(
                          fontSize: 13.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'IMUS CITY, CAVITE',
                        style: pw.TextStyle(
                          fontSize: 9.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Tel. No.: (046) 402 7164 / Email:barangaypoblacion2b@gmail.com',
                        style: const pw.TextStyle(fontSize: 8.5),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 66),
              ],
            ),
            pw.SizedBox(height: 8),
            pw.Container(
              height: 2,
              color: PdfColor.fromHex('#0F2A56'),
            ),
            pw.SizedBox(height: 16),

            if (spec.formCode != null) ...[
              pw.Center(
                child: pw.Text(
                  spec.formCode!,
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 4),
            ],

            // Certificate Title
            pw.Center(
              child: pw.Text(
                spec.title,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                  decoration: pw.TextDecoration.underline,
                ),
              ),
            ),
            pw.SizedBox(height: 18),

            // Salutation
            if (spec.salutation.isNotEmpty) ...[
              pw.Text(
                spec.salutation,
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 12),
            ],

            // Editable Body Paragraphs
            for (int i = 0; i < paragraphs.length; i++) ...[
              buildParagraph(paragraphs[i]),
              if (i < paragraphs.length - 1) pw.SizedBox(height: 10),
            ],
            pw.Spacer(),

            // Signatories & Control Number
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (spec.hasApplicantSignatureLine) ...[
                      if (spec.printApplicantNameAboveSignature) ...[
                        pw.Text(
                          cleanName,
                          style: pw.TextStyle(
                            fontSize: 10.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                      ] else
                        pw.SizedBox(height: 24),
                      pw.Container(
                        width: 180,
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(
                            top: pw.BorderSide(
                                width: 0.8, color: PdfColors.black),
                          ),
                        ),
                        padding: const pw.EdgeInsets.only(top: 3),
                        child: pw.Text(
                          spec.signatureCaption,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                      pw.SizedBox(height: 12),
                    ],
                    pw.Text(
                      '${spec.controlLabel}: $cleanCtrl',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    if (spec.includeHealthWorkerSignatory) ...[
                      pw.Text(
                        (healthWorker != null && healthWorker.trim().isNotEmpty)
                            ? healthWorker.trim().toUpperCase()
                            : 'MA. CHARITO G. MANLANGIT',
                        style: pw.TextStyle(
                          fontSize: 10.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Barangay Health Worker/Medical Personnel',
                        style: const pw.TextStyle(fontSize: 8.5),
                      ),
                      pw.SizedBox(height: 16),
                    ],
                    pw.Text(
                      captainName,
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Punong Barangay',
                      style: const pw.TextStyle(fontSize: 9.5),
                    ),
                    if (!spec.includeHealthWorkerSignatory &&
                        barangaySecretary != null &&
                        barangaySecretary.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 14),
                      if (spec.secretaryAsWitness) ...[
                        pw.Text(
                          'Witnessed by:',
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                        pw.SizedBox(height: 6),
                      ],
                      pw.Text(
                        barangaySecretary.trim().toUpperCase(),
                        style: pw.TextStyle(
                          fontSize: 10.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Barangay Secretary',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }
}