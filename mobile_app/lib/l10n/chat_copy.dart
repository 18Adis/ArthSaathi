import 'package:flutter/widgets.dart';

/// Phase 2 UI-only copy. Existing AppLocalizations continue to handle all
/// errors, permission notices, voice status, and source labels.
class ChatCopy {
  ChatCopy.of(BuildContext context)
    : _language = Localizations.localeOf(context).languageCode;

  final String _language;
  List<String> get _values => _localized[_language] ?? _localized['en']!;
  String get title => _values[0];
  String get placeholder => _values[1];
  String get suggested => _values[2];
  String get followUp => _values[3];
  String get thinking => _values[4];
  String get draftRetry => _values[5];
  List<String> get starters => _values.sublist(6, 9);
  String simple(String question) => '${_values[9]} $question';
  String example(String question) => '${_values[10]} $question';
  String get existingDraft => _values[11];

  static const languages = <String, String>{
    'en-IN': 'English',
    'hi-IN': 'हिन्दी',
    'gu-IN': 'ગુજરાતી',
    'mr-IN': 'मराठी',
    'ta-IN': 'தமிழ்',
    'ml-IN': 'മലയാളം',
  };

  static const _localized = <String, List<String>>{
    'en': [
      'Ask Saathi',
      'Ask Saathi anything…',
      'Try asking',
      'Follow-up questions',
      'Preparing your answer…',
      'Try this question again',
      'How do I check if a loan offer is genuine?',
      'What is a monthly budget?',
      'How can I stay safe when using UPI?',
      'Explain in simpler words:',
      'Give a practical example for this question:',
      'Finish or clear your current draft first.',
    ],
    'hi': [
      'साथी से पूछें',
      'साथी से कुछ भी पूछें…',
      'ये सवाल पूछें',
      'अगले सवाल',
      'आपका जवाब तैयार हो रहा है…',
      'यह सवाल फिर पूछें',
      'मैं कैसे जाँचूँ कि ऋण प्रस्ताव असली है?',
      'मासिक बजट क्या है?',
      'UPI का सुरक्षित उपयोग कैसे करें?',
      'सरल शब्दों में समझाएँ:',
      'इस सवाल का व्यावहारिक उदाहरण दें:',
      'पहले अपना मौजूदा मसौदा पूरा करें या हटाएँ।',
    ],
    'gu': [
      'સાથીને પૂછો',
      'સાથીને કંઈપણ પૂછો…',
      'આ પ્રશ્નો પૂછો',
      'આગળના પ્રશ્નો',
      'તમારો જવાબ તૈયાર થઈ રહ્યો છે…',
      'આ પ્રશ્ન ફરી પૂછો',
      'લોન ઓફર સાચી છે કે નહીં તે કેવી રીતે તપાસું?',
      'માસિક બજેટ શું છે?',
      'UPI નો સુરક્ષિત ઉપયોગ કેવી રીતે કરું?',
      'સરળ શબ્દોમાં સમજાવો:',
      'આ પ્રશ્ન માટે વ્યવહારુ ઉદાહરણ આપો:',
      'પહેલાં હાલનો ડ્રાફ્ટ પૂર્ણ કરો અથવા દૂર કરો.',
    ],
    'mr': [
      'साथीला विचारा',
      'साथीला काहीही विचारा…',
      'हे प्रश्न विचारा',
      'पुढील प्रश्न',
      'तुमचे उत्तर तयार होत आहे…',
      'हा प्रश्न पुन्हा विचारा',
      'कर्जाची ऑफर खरी आहे हे कसे तपासावे?',
      'मासिक बजेट म्हणजे काय?',
      'UPI सुरक्षितपणे कसे वापरावे?',
      'सोप्या शब्दांत समजावून सांगा:',
      'या प्रश्नाचे व्यावहारिक उदाहरण द्या:',
      'आधी सध्याचा मसुदा पूर्ण करा किंवा काढून टाका.',
    ],
    'ta': [
      'சாதியிடம் கேளுங்கள்',
      'சாதியிடம் எதையும் கேளுங்கள்…',
      'இந்தக் கேள்விகளைக் கேளுங்கள்',
      'தொடர்ந்து கேளுங்கள்',
      'உங்கள் பதில் தயாராகிறது…',
      'இந்தக் கேள்வியை மீண்டும் கேளுங்கள்',
      'கடன் சலுகை உண்மையானதா என்பதை எப்படிச் சரிபார்ப்பது?',
      'மாதாந்திர பட்ஜெட் என்றால் என்ன?',
      'UPI ஐ பாதுகாப்பாக பயன்படுத்துவது எப்படி?',
      'எளிய வார்த்தைகளில் விளக்கவும்:',
      'இந்தக் கேள்விக்கு ஒரு நடைமுறை உதாரணம் தரவும்:',
      'உள்ள வரைவை முதலில் முடிக்கவும் அல்லது அழிக்கவும்.',
    ],
    'ml': [
      'സാഥിയോട് ചോദിക്കൂ',
      'സാഥിയോട് എന്തും ചോദിക്കൂ…',
      'ഈ ചോദ്യങ്ങൾ ചോദിക്കൂ',
      'തുടർചോദ്യങ്ങൾ',
      'നിങ്ങളുടെ മറുപടി തയ്യാറാകുന്നു…',
      'ഈ ചോദ്യം വീണ്ടും ചോദിക്കൂ',
      'വായ്പാ ഓഫർ യഥാർഥമാണോ എന്ന് എങ്ങനെ പരിശോധിക്കാം?',
      'പ്രതിമാസ ബജറ്റ് എന്താണ്?',
      'UPI സുരക്ഷിതമായി എങ്ങനെ ഉപയോഗിക്കാം?',
      'ലളിതമായ വാക്കുകളിൽ വിശദീകരിക്കുക:',
      'ഈ ചോദ്യത്തിന് പ്രായോഗിക ഉദാഹരണം നൽകുക:',
      'ആദ്യം നിലവിലെ ഡ്രാഫ്റ്റ് പൂർത്തിയാക്കുക അല്ലെങ്കിൽ മായ്ക്കുക.',
    ],
  };
}
