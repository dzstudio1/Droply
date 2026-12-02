import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:droply_app/features/converters/data/ffmpeg_tool.dart';
import 'package:droply_app/features/converters/data/office_converter.dart';

void main() {
  late Directory root;
  late bool officeAvailable;
  const converter = OfficeConverter();

  setUpAll(() async {
    officeAvailable = await converter.isAvailable();
  });

  setUp(() async {
    root = await Directory.systemTemp.createTemp('droply-office-');
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  String path(String name) => root.uri.resolve(name).toFilePath();

  test('detecta disponibilidade do LibreOffice', () async {
    expect(await converter.isAvailable(), officeAvailable);
  });

  test('converte texto para PDF', () async {
    if (!officeAvailable) return;
    final source = File(path('anotacao.txt'));
    final destination = path('anotacao.pdf');
    await source.writeAsString('Documento de teste do Droply.');

    await converter.convert(
      sourcePath: source.path,
      destinationPath: destination,
    );

    final bytes = await File(destination).readAsBytes();
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('converte CSV para XLSX', () async {
    if (!officeAvailable) return;
    final source = File(path('dados.csv'));
    final destination = path('dados.xlsx');
    await source.writeAsString('nome,valor\nAlpha,10\nBeta,20\n');

    await converter.convert(
      sourcePath: source.path,
      destinationPath: destination,
    );

    final bytes = await File(destination).readAsBytes();
    expect(bytes.take(2).toList(), [0x50, 0x4b]);
  });

  test('recusa formato de destino nao suportado', () async {
    final source = File(path('origem.txt'));
    await source.writeAsString('teste');

    expect(
      () => converter.convert(
        sourcePath: source.path,
        destinationPath: path('saida.exe'),
      ),
      throwsA(isA<ConversionException>()),
    );
  });

  test('nao sobrescreve destino sem permissao', () async {
    final source = File(path('origem.txt'));
    final destination = File(path('saida.pdf'));
    await source.writeAsString('texto');
    await destination.writeAsString('original');

    expect(
      () => converter.convert(
        sourcePath: source.path,
        destinationPath: destination.path,
      ),
      throwsA(isA<ConversionException>()),
    );
    expect(await destination.readAsString(), 'original');
  });
}
