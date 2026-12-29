import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'api_service.dart';

class VoiceService {
  static Future<String> transcribe(
    Uint8List audio,
    String language,
  ) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiService.baseUrl}/api/v1/voice/stt'),
    );

    request.fields['language'] = language;

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        audio,
        filename: 'recording.wav',
        contentType: MediaType('audio', 'wav'),
      ),
    );

    final streamed = await request.send().timeout(
      const Duration(seconds: 50),
    );

    final response = await http.Response.fromStream(
      streamed,
    ).timeout(const Duration(seconds: 50));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['transcript'] as String;
    }

    throw Exception('Speech recognition failed');
  }

  static Future<Uint8List> synthesize(
    String text,
    String language,
  ) async {
    final response = await http.post(
      Uri.parse('${ApiService.baseUrl}/api/v1/voice/tts'),

      headers: {
        'Content-Type': 'application/json',
      },

      body: jsonEncode({
        'text': text,
        'language': language,
      }),
    ).timeout(const Duration(seconds: 50));

    if (response.statusCode == 200) {
      return response.bodyBytes;
    }

    throw Exception('Speech synthesis failed');
  }

  // Convert raw 16-bit PCM recording into a WAV file.
  static Uint8List pcmToWav(Uint8List pcm) {
    const sampleRate = 16000;
    const channels = 1;
    const bitsPerSample = 16;

    final wav = Uint8List(44 + pcm.length);
    final header = ByteData.sublistView(wav);

    void writeText(int offset, String text) {
      wav.setRange(
        offset,
        offset + text.length,
        ascii.encode(text),
      );
    }

    writeText(0, 'RIFF');

    header.setUint32(4, 36 + pcm.length, Endian.little);

    writeText(8, 'WAVE');
    writeText(12, 'fmt ');

    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, channels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);

    header.setUint32(
      28,
      sampleRate * channels * bitsPerSample ~/ 8,
      Endian.little,
    );

    header.setUint16(
      32,
      channels * bitsPerSample ~/ 8,
      Endian.little,
    );

    header.setUint16(34, bitsPerSample, Endian.little);

    writeText(36, 'data');

    header.setUint32(40, pcm.length, Endian.little);

    wav.setRange(44, wav.length, pcm);

    return wav;
  }

  // Keep speech requests within the Sarvam text limit.
  static List<String> speechChunks(String text) {
    final characters = text.trim().runes.toList();
    final chunks = <String>[];

    int start = 0;

    while (start < characters.length) {
      int end = start + 2200;

      if (end > characters.length) {
        end = characters.length;
      } else {
        int boundary = end;

        while (boundary > start + 1000 &&
            characters[boundary - 1] != 32) {
          boundary--;
        }

        if (boundary > start + 1000) {
          end = boundary;
        }
      }

      final chunk = String.fromCharCodes(
        characters.sublist(start, end),
      ).trim();

      if (chunk.isNotEmpty) {
        chunks.add(chunk);
      }

      start = end;
    }

    return chunks;
  }
}
