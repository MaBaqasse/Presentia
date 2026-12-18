import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Export de la liste d'une séance (Personne 3).
/// Une ligne = [nom, prénom, statut, méthode d'appel].
class ExportService {
  ExportService._();

  static const entetes = ['Nom', 'Prénom', 'Statut', 'Méthode'];

  /// CSV séparé par des points-virgules (ouvert correctement par Excel en
  /// français), avec un BOM pour les accents.
  static String csv(List<List<String>> lignes) {
    String cellule(String v) => '"${v.replaceAll('"', '""')}"';
    final tout = [entetes, ...lignes];
    return '\uFEFF${tout.map((l) => l.map(cellule).join(';')).join('\r\n')}';
  }

  static Future<void> copierCsv(List<List<String>> lignes) =>
      Clipboard.setData(ClipboardData(text: csv(lignes)));

  /// Télécharge (web) ou partage (téléphone) un PDF.
  static Future<void> partagerPdf(
      String titre, List<List<String>> lignes, String nomFichier) async {
    final doc = pw.Document();
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (_) => [
        pw.Text(titre,
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 16),
        pw.TableHelper.fromTextArray(headers: entetes, data: lignes),
      ],
    ));
    await Printing.sharePdf(bytes: await doc.save(), filename: nomFichier);
  }
}