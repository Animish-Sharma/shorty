import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiService {
  static const String _apiKey = 'YOUR_GOOGLE';
  late final GenerativeModel _model;

  GeminiService() {
    _model = GenerativeModel(
      model: 'gemini-2.5-flash', 
      apiKey: _apiKey,
    );
  }

  // 1. SUMMARIZE RAW TEXT (For PDFs/Typed Text)
  String _buildPrompt(String? userPrompt, String defaultText) {
    if (userPrompt != null && userPrompt.trim().isNotEmpty) {
      return "$userPrompt\n\n(Context below):";
    }
    return "$defaultText\n\n";
  }

  // 1. SUMMARIZE RAW TEXT
  Future<String?> summarizeText(String text, {String? customPrompt}) async {
    try {
      final mainInstruction = _buildPrompt(customPrompt, "Read the following text and provide a structured summary with bullet points and a friendly tone:");
      final content = [Content.text("$mainInstruction\n$text")];
      final response = await _model.generateContent(content);
      return response.text;
    } catch (e) {
      return "Error generating summary: $e";
    }
  }

  // 2. SUMMARIZE SINGLE IMAGE
  Future<String?> summarizeImage(Uint8List imageBytes, {String? customPrompt}) async {
    try {
      final mainInstruction = _buildPrompt(customPrompt, "Look at this image. If it contains text (like notes), transcribe and summarize it. If it's a diagram, explain it.");
      final promptPart = TextPart(mainInstruction);
      final imagePart = DataPart('image/jpeg', imageBytes);
      
      final content = [Content.multi([promptPart, imagePart])];
      final response = await _model.generateContent(content);
      return response.text;
    } catch (e) {
      return "Error analyzing image: $e";
    }
  }

  // 3. SUMMARIZE HANDWRITING (Multi-Image)
  Future<String?> summarizeHandwriting(List<Uint8List> images, String extraText, {String? customPrompt}) async {
    try {
      final inputs = <Part>[];

      // Custom or Default Instructions
      String instructions = customPrompt != null && customPrompt.trim().isNotEmpty
          ? "$customPrompt\n\n(Images and extracted text provided below):"
          : "Please look at these images of handwritten notes and the following digital text.\n"
            "1. Transcribe the handwriting into clear text.\n"
            "2. Combine it with the provided digital text.\n"
            "3. Create a structured summary with bullet points.";

      inputs.add(TextPart("$instructions\n\nDigital Context: $extraText"));

      for (var imgBytes in images) {
        inputs.add(DataPart('image/jpeg', imgBytes));
      }

      final content = [Content.multi(inputs)];
      final response = await _model.generateContent(content);
      return response.text;
    } catch (e) {
      return "Error processing notes: $e";
    }
  }
}