import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import '../services/certificate_pdf_service.dart';
import 'portal_widgets.dart';

class CertificatePreviewDialog extends StatefulWidget {
  final String certificateType;
  final String requesterName;
  final String requesterAddress;
  final String purpose;
  final String controlNumber;
  final Map<String, dynamic> details;
  final String? punongBarangay;
  final String? barangaySecretary;
  final String? healthWorker;

  const CertificatePreviewDialog({
    super.key,
    required this.certificateType,
    required this.requesterName,
    required this.requesterAddress,
    required this.purpose,
    required this.controlNumber,
    this.details = const {},
    this.punongBarangay,
    this.barangaySecretary,
    this.healthWorker,
  });

  @override
  State<CertificatePreviewDialog> createState() =>
      _CertificatePreviewDialogState();
}

class _CertificatePreviewDialogState extends State<CertificatePreviewDialog> {
  late final CertificateTemplateSpec _spec;
  late final TextEditingController _bodyCtrl;

  bool _editingBody = false;
  bool _busy = false;
  int _revision = 0;
  Future<Uint8List>? _pdfFuture;

  @override
  void initState() {
    super.initState();
    _spec = CertificatePdfService.buildSpec(
      certificateType: widget.certificateType,
      requesterName: widget.requesterName,
      requesterAddress: widget.requesterAddress,
      purpose: widget.purpose,
      details: widget.details,
    );
    _bodyCtrl = TextEditingController(text: _spec.defaultBodyText);
  }

  @override
  void dispose() {
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<Uint8List> _getPdf() {
    return _pdfFuture ??= CertificatePdfService.buildCertificatePdf(
      certificateType: widget.certificateType,
      requesterName: widget.requesterName,
      requesterAddress: widget.requesterAddress,
      purpose: widget.purpose,
      controlNumber: widget.controlNumber,
      details: widget.details,
      punongBarangay: widget.punongBarangay,
      barangaySecretary: widget.barangaySecretary,
      healthWorker: widget.healthWorker,
      editedBodyText: _bodyCtrl.text,
    );
  }

  void _applyBodyChanges() {
    setState(() {
      _pdfFuture = null;
      _revision++;
      _editingBody = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final safeName = widget.requesterName.trim().isEmpty
        ? 'Certificate'
        : widget.requesterName.trim();
    final safeCtrl = widget.controlNumber.trim().isEmpty
        ? 'POB2B'
        : widget.controlNumber.trim();
    final fileName = '${safeCtrl}_$safeName.pdf'.replaceAll(' ', '_');

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.all(20),
      child: SizedBox(
        width: 900,
        height: 720,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              color: navy,
              child: Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.certificateType,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${_spec.controlLabel}: $safeCtrl · $safeName',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _editingBody = !_editingBody),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: _editingBody
                          ? Colors.white.withValues(alpha: 0.16)
                          : null,
                      side: const BorderSide(color: Colors.white38),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                    icon: Icon(
                      _editingBody
                          ? Icons.visibility_outlined
                          : Icons.edit_outlined,
                      size: 17,
                    ),
                    label: Text(
                      _editingBody ? 'Back to Preview' : 'Edit Body Text',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () async {
                            setState(() => _busy = true);
                            try {
                              final bytes = await _getPdf();
                              await Printing.sharePdf(
                                bytes: bytes,
                                filename: fileName,
                              );
                            } finally {
                              if (mounted) setState(() => _busy = false);
                            }
                          },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white38),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                    icon: const Icon(Icons.download_outlined, size: 17),
                    label: const Text(
                      'Download PDF',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _busy
                        ? null
                        : () async {
                            setState(() => _busy = true);
                            try {
                              final bytes = await _getPdf();
                              await Printing.layoutPdf(
                                name: fileName,
                                onLayout: (_) async => bytes,
                              );
                            } finally {
                              if (mounted) setState(() => _busy = false);
                            }
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                    ),
                    icon: const Icon(Icons.print_outlined, size: 17),
                    label: const Text(
                      'Print Certificate',
                      style: TextStyle(
                          fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Close Preview',
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _editingBody
                  ? Container(
                      color: const Color(0xFFF8FAFC),
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Editing Body Only — Header, Title, Salutation, Control No., and Signatories remain locked.',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: navy,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: TextField(
                              controller: _bodyCtrl,
                              maxLines: null,
                              expands: true,
                              textAlignVertical: TextAlignVertical.top,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.5,
                              ),
                              decoration: const InputDecoration(
                                labelText:
                                    'Certificate Body Text (Separate paragraphs with a blank line)',
                                alignLabelWithHint: true,
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () {
                                  _bodyCtrl.text = _spec.defaultBodyText;
                                },
                                child: const Text('Reset to Default'),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _editingBody = false),
                                child: const Text('Cancel'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.icon(
                                onPressed: _applyBodyChanges,
                                style: FilledButton.styleFrom(
                                  backgroundColor: navy,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 18, vertical: 12),
                                ),
                                icon: const Icon(Icons.check, size: 17),
                                label: const Text('Apply Body Changes'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  : Container(
                      color: const Color(0xFFE5E7EB),
                      child: PdfPreview(
                        key: ValueKey(_revision),
                        initialPageFormat: PdfPageFormat.a4,
                        canChangeOrientation: false,
                        canChangePageFormat: false,
                        useActions: false,
                        pdfFileName: fileName,
                        previewPageMargin: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 18),
                        build: (_) => _getPdf(),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}