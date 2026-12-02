import '../resident_data.dart';
import 'chat_config.dart';

/// One answer from the assistant.
class ChatReply {
  const ChatReply(
    this.text, {
    this.suggestions = const [],
    this.contactSecretary = false,
    this.certificateName,
  });

  final String text;

  /// Quick-reply buttons shown under the answer.
  final List<String> suggestions;

  /// True when the resident should be sent to the Barangay Secretary. The
  /// chat then shows the secretary's contact card.
  final bool contactSecretary;

  /// The certificate this answer was about, so a follow-up such as
  /// "how much?" knows what it refers to.
  final String? certificateName;

  factory ChatReply.unavailable() => const ChatReply(
        "I can't load the certificate information right now. "
        'Please contact the $secretaryName at $secretaryPhone.',
        contactSecretary: true,
      );
}

/// Answers questions about certificates using only the certificate list.
/// It understands English and Tagalog (Taglish). It never guesses: anything
/// it cannot find in the list is sent to the Barangay Secretary.
class ChatEngine {
  const ChatEngine();

  // Spelling variants mapped to one word before matching.
  static const _alias = {
    'pano': 'paano',
    'brgy': 'barangay',
    'cert': 'certificate',
    'certs': 'certificates',
    'certification': 'certificate',
    'clearances': 'clearance',
    'ids': 'id',
    'indigent': 'indigency',
    'tirahan': 'residency',
    'residence': 'residency',
    'negosyo': 'business',
    'tindahan': 'business',
    'thx': 'thanks',
    'ty': 'thanks',
  };

  // Phrases are already normalised (lower case, no punctuation).
  static const _requirement = [
    'requirement', 'requirements', 'kailangan', 'kailangang', 'dalhin',
    'dadalhin', 'bring', 'needed', 'documents', 'document', 'dokumento',
    'papeles', 'submit', 'isusumite', 'ipasa', 'what do i need',
    'do i need', 'what to bring', 'i need to bring',
  ];
  static const _fee = [
    'fee', 'fees', 'bayad', 'magkano', 'how much', 'cost', 'price', 'presyo',
    'libre', 'free', 'payment', 'singil', 'charge', 'charges', 'pesos',
    'pay', 'babayaran',
  ];
  static const _time = [
    'how long', 'gaano katagal', 'ilang araw', 'how many days', 'processing',
    'matagal', 'tagal', 'abutin', 'how soon', 'gaano kabilis', 'turnaround',
    'release', 'same day', 'kailan makukuha', 'kailan makuha',
    'when can i get', 'be ready',
  ];
  static const _apply = [
    'how to', 'how do i', 'how can i', 'paano', 'saan', 'where', 'apply',
    'mag apply', 'magapply', 'request', 'mag request', 'magrequest',
    'kumuha', 'kukuha', 'kuha', 'makakuha', 'makakakuha', 'magpakuha',
    'online', 'renew', 'magrenew', 'renewal', 'nawala', 'lost',
    'replacement', 'palit', 'office hours', 'hours', 'schedule', 'oras',
    'bukas', 'open', 'address', 'location', 'punta', 'pumunta',
    'appointment', 'walk in',
  ];
  static const _about = [
    'what is', 'ano ang', 'ano po ang', 'ano yung', 'ano yong', 'ano ito',
    'para saan', 'what for', 'meaning', 'purpose', 'explain', 'describe',
    'description', 'about', 'define', 'what does', 'gamit',
  ];
  static const _list = [
    'what certificates', 'which certificates', 'available certificates',
    'list', 'anong certificates', 'ano ang mga certificates',
    'mga certificates', 'types', 'klase', 'uri', 'what can i get',
    'ano ano', 'ano pang', 'certificates', 'all',
  ];
  static const _all = ['lahat', 'all', 'every', 'each', 'bawat'];
  static const _greet = [
    'hi', 'hello', 'hey', 'hola', 'good morning', 'good afternoon',
    'good evening', 'kumusta', 'kamusta', 'musta', 'magandang umaga',
    'magandang hapon', 'magandang gabi', 'magandang araw',
  ];
  static const _thanks = [
    'thanks', 'thank you', 'salamat', 'maraming salamat', 'salamat po',
  ];

  // Words that say nothing about which certificate is meant.
  static const _ignore = {
    'certificate', 'certificates', 'of', 'the', 'and', 'for', 'a', 'an',
  };
  static const _generic = {'barangay'};

  /// Lower case, punctuation removed, spelling variants unified.
  static String normalize(String s) {
    final cleaned = s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9ñ\s]'), ' ');
    return cleaned
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .map((t) => _alias[t] ?? t)
        .join(' ');
  }

  // Long, distinctive words that misspellings are corrected to. Kept short on
  // purpose so ordinary words are never "corrected" by mistake.
  static const _vocab = [
    'requirement', 'requirements', 'certificate', 'certificates', 'clearance',
    'residency', 'indigency', 'business', 'barangay', 'processing', 'magkano',
    'katagal', 'kailangan', 'payment', 'schedule',
  ];

  static int _distance(String a, String b) {
    if (a == b) return 0;
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = List<int>.filled(b.length + 1, 0);
      cur[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        var v = prev[j] + 1;
        if (cur[j - 1] + 1 < v) v = cur[j - 1] + 1;
        if (prev[j - 1] + cost < v) v = prev[j - 1] + cost;
        cur[j] = v;
      }
      prev = cur;
    }
    return prev[b.length];
  }

  /// Fixes small spelling mistakes ("baranggay clearence" becomes "barangay
  /// clearance"). Only words of 6+ letters are touched, and only when exactly
  /// one known word is the closest match.
  String _fixTypos(String norm, List<CertificateInfo> certs) {
    final vocab = <String>{..._vocab};
    for (final c in certs) {
      for (final t in normalize(c.name).split(' ')) {
        if (t.length >= 7) vocab.add(t);
      }
    }
    return norm.split(' ').map((t) {
      if (t.length < 6 || vocab.contains(t)) return t;
      final limit = t.length >= 8 ? 2 : 1;
      String? best;
      var bestD = 99;
      var tie = false;
      for (final w in vocab) {
        if ((w.length - t.length).abs() > limit) continue;
        final d = _distance(t, w);
        if (d > limit) continue;
        if (d < bestD) {
          best = w;
          bestD = d;
          tie = false;
        } else if (d == bestD) {
          tie = true;
        }
      }
      return (best != null && !tie) ? best : t;
    }).join(' ');
  }

  static bool _has(String padded, List<String> phrases) {
    for (final p in phrases) {
      if (padded.contains(' $p ')) return true;
    }
    return false;
  }

  /// Certificates the message refers to. Several results mean the message
  /// fits more than one certificate equally well.
  List<CertificateInfo> _detect(String norm, List<CertificateInfo> certs) {
    var text = ' $norm ';
    // "valid ID" is a requirement, not the Barangay ID certificate.
    for (final p in const [
      'valid id', 'valid ids', 'government id', 'gov id', 'photo id',
      'id photo', 'id picture', '1x1 photo',
    ]) {
      text = text.replaceAll(' $p ', ' ');
    }
    final words = text.split(' ').where((w) => w.isNotEmpty).toSet();

    var best = 0;
    var found = <CertificateInfo>[];
    for (final c in certs) {
      var score = 0;
      var distinct = 0;
      for (final t in normalize(c.name).split(' ')) {
        if (t.isEmpty || _ignore.contains(t) || !words.contains(t)) continue;
        if (_generic.contains(t)) {
          score += 1;
        } else {
          score += 2;
          distinct++;
        }
      }
      if (distinct == 0) continue;
      if (score > best) {
        best = score;
        found = [c];
      } else if (score == best) {
        found.add(c);
      }
    }
    return found;
  }

  ChatReply reply(
    String message,
    List<CertificateInfo> certs, {
    String? lastCertificate,
  }) {
    final norm = _fixTypos(normalize(message), certs);
    if (norm.isEmpty) {
      return const ChatReply('Please type your question about a certificate.');
    }
    final p = ' $norm ';
    final wantReq = _has(p, _requirement);
    final wantFee = _has(p, _fee);
    final wantTime = _has(p, _time);
    final wantApply = _has(p, _apply);
    final wantAbout = _has(p, _about);
    final wantList = _has(p, _list);
    final wantsAll = _has(p, _all);
    final data = wantReq || wantFee || wantTime;

    final found = _detect(norm, certs);
    final ambiguous = found.length > 1;
    CertificateInfo? cert = found.length == 1 ? found.first : null;

    // Greetings and thanks, when nothing else was asked.
    if (found.isEmpty && !data && !wantApply && !wantAbout && !wantList) {
      if (_has(p, _thanks)) {
        return const ChatReply(
            "You're welcome! Ask me anytime about certificates.");
      }
      if (_has(p, _greet)) return greeting();
      return _fallback();
    }

    // Follow-up such as "how much?" after talking about a certificate.
    if (cert == null &&
        found.isEmpty &&
        data &&
        !wantsAll &&
        lastCertificate != null) {
      for (final c in certs) {
        if (c.name == lastCertificate) cert = c;
      }
    }

    if (ambiguous) {
      if (wantApply && !data) return _applyReply(null);
      return _askWhich(found, _topic(wantReq, wantFee, wantTime));
    }

    if (data) {
      if (cert == null) {
        if (wantsAll || ((wantFee || wantTime) && !wantReq)) {
          return _allCertificates(certs, wantReq, wantFee, wantTime);
        }
        return _askWhich(certs, _topic(wantReq, wantFee, wantTime));
      }
      return _answerFor(cert, wantReq, wantFee, wantTime);
    }

    if (wantApply) return _applyReply(cert);

    if (cert != null) return _summary(cert);

    // "what certificates are there?" with no name.
    if (wantList) return _listReply(certs);

    // Anything else (for example "what is the weather") is not something
    // this assistant knows.
    return _fallback();
  }

  // ── answers ─────────────────────────────────────────────────────────────

  ChatReply greeting() => const ChatReply(
        "Hello! I'm the Barangay Poblacion II-B assistant. I can answer "
        'questions about certificates: requirements, fees and processing time. '
        'What would you like to know?',
        suggestions: [
          'What certificates are available?',
          'How much are the fees?',
          'How long does it take?',
        ],
      );

  ChatReply _fallback() => const ChatReply(
        "Sorry, I don't have an answer for that. I can help with questions "
        'about certificates, like requirements, fees and processing time. '
        'For anything else, please contact the $secretaryName at '
        '$secretaryPhone.',
        contactSecretary: true,
        suggestions: ['What certificates are available?'],
      );

  String _topic(bool req, bool fee, bool time) {
    if (req) return 'Requirements for';
    if (fee) return 'Fee for';
    if (time) return 'Processing time for';
    return 'Tell me about';
  }

  ChatReply _askWhich(List<CertificateInfo> options, String topic) {
    if (options.isEmpty) return _fallback();
    return ChatReply(
      'Which certificate do you mean?',
      suggestions: [for (final c in options) '$topic ${c.name}'],
    );
  }

  ChatReply _listReply(List<CertificateInfo> certs) {
    if (certs.isEmpty) return _fallback();
    return ChatReply(
      'These are the certificates I can tell you about:\n'
      '${certs.map((c) => '• ${c.name}').join('\n')}\n\n'
      'Tap one to learn more.',
      suggestions: [for (final c in certs) 'Tell me about ${c.name}'],
    );
  }

  ChatReply _applyReply(CertificateInfo? cert) {
    final intro = cert != null && cert.requirements.isNotEmpty
        ? 'To get a ${cert.name} you will need:\n'
            '${cert.requirements.map((r) => '• $r').join('\n')}\n\n'
        : '';
    return ChatReply(
      '${intro}This app only shows certificate information, so you cannot '
      'request a certificate here. For how, where and when to apply, please '
      'contact the $secretaryName at $secretaryPhone.',
      contactSecretary: true,
      certificateName: cert?.name,
    );
  }

  ChatReply _answerFor(
      CertificateInfo c, bool req, bool fee, bool time) {
    final parts = <String>[];
    final missing = <String>[];

    if (req) {
      if (c.requirements.isEmpty) {
        missing.add('requirements');
      } else {
        parts.add('Requirements for ${c.name}:\n'
            '${c.requirements.map((r) => '• $r').join('\n')}');
      }
    }
    if (fee) {
      if (c.fee.isEmpty) {
        missing.add('fee');
      } else if (c.fee.trim().toLowerCase() == 'free') {
        parts.add('The ${c.name} is free of charge.');
      } else {
        parts.add('The fee for ${c.name} is ${c.fee}.');
      }
    }
    if (time) {
      if (c.processingTime.isEmpty) {
        missing.add('processing time');
      } else {
        parts.add('Processing time for ${c.name}: ${c.processingTime}.');
      }
    }
    if (missing.isNotEmpty) {
      parts.add("I don't have the ${missing.join(' and ')} for this "
          'certificate. Please contact the $secretaryName at '
          '$secretaryPhone.');
    }
    return ChatReply(
      parts.join('\n\n'),
      contactSecretary: missing.isNotEmpty,
      certificateName: c.name,
      suggestions: [
        if (!req) 'Requirements for ${c.name}',
        if (!fee) 'Fee for ${c.name}',
        if (!time) 'Processing time for ${c.name}',
      ],
    );
  }

  ChatReply _summary(CertificateInfo c) {
    final parts = <String>[c.name];
    if (c.description.isNotEmpty) parts.add(c.description);
    if (c.requirements.isNotEmpty) {
      parts.add('Requirements:\n${c.requirements.map((r) => '• $r').join('\n')}');
    }
    final facts = <String>[
      if (c.fee.isNotEmpty) 'Fee: ${c.fee}',
      if (c.processingTime.isNotEmpty) 'Processing time: ${c.processingTime}',
    ];
    if (facts.isNotEmpty) parts.add(facts.join('\n'));
    if (parts.length == 1) {
      return ChatReply(
        "I don't have details for ${c.name}. Please contact the "
        '$secretaryName at $secretaryPhone.',
        contactSecretary: true,
        certificateName: c.name,
      );
    }
    return ChatReply(parts.join('\n\n'), certificateName: c.name);
  }

  ChatReply _allCertificates(
      List<CertificateInfo> certs, bool req, bool fee, bool time) {
    final blocks = <String>[];
    for (final c in certs) {
      final lines = <String>[
        if (fee) 'Fee: ${c.fee.isEmpty ? 'not listed' : c.fee}',
        if (time)
          'Processing time: ${c.processingTime.isEmpty ? 'not listed' : c.processingTime}',
        if (req)
          'Requirements: ${c.requirements.isEmpty ? 'not listed' : c.requirements.join(', ')}',
      ];
      blocks.add('${c.name}\n${lines.map((l) => '• $l').join('\n')}');
    }
    if (blocks.isEmpty) return _fallback();
    return ChatReply(
      "Here's what I have for each certificate:\n\n${blocks.join('\n\n')}",
      suggestions: [for (final c in certs) 'Tell me about ${c.name}'],
    );
  }
}