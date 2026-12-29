"""Conservative intent router: explicit task requests map to known local tools."""
import re
import unicodedata
from agents.fraud_guard import analyze_fraud

PATTERNS = {
    "fraud": r"\b(?:check|screen|scan|analyse|analyze|verify)\s+(?:this|my|the)\s+(?:message|sms|email|screenshot|loan offer|offer|scam)\b|\bis this (?:message|sms|offer|loan|email)\b.*\b(?:genuine|scam|fraud|safe)\b|इस संदेश की जांच|इस मैसेज|આ મેસેજ તપાસ|हा संदेश तपास|இந்த செய்தியை சரிபார்|ഈ സന്ദേശം പരിശോധ",
    "emi": r"\b(?:calculate|compute|estimate|work out|find)\s+(?:my |the |monthly |loan )?emi\b|\bemi\s+for\s+\d|ईएमआई निकाल|ईएमआई की गणना|emi ગણ|ईएमआय मोज|emi கணக்கிட|emi കണക്കാക്ക",
    "document": r"\b(?:read|explain|summarize|summarise|upload|scan)\s+(?:my |this |the |a )?(?:financial document|loan agreement|bank statement|pdf|document)\b|दस्तावेज़ पढ़|दस्तावेज समझ|દસ્તાવેજ વાંચ|कागदपत्र वाच|ஆவணத்தை படி|രേഖ വായിക്ക",
    "schemes": r"\b(?:find|show|suggest|match|check)\s+(?:me |my |the |government |eligible )?(?:government schemes?|schemes? for me|schemes? i qualify for|schemes? i am eligible for)\b|\b(?:which|what) schemes? (?:am i|do i qualify|can i apply)\b|मेरे लिए योजना|મારા માટે યોજના|माझ्यासाठी योजना|எனக்கான திட்டம்|എനിക്കുള്ള പദ്ധതി",
    "budget": r"\b(?:create|make|plan|build|set up)\s+(?:me |a |my |the |monthly )?budget\b|मेरा बजट बना|મારું બજેટ|माझे बजेट|எனது பட்ஜெட்|എന്റെ ബജറ്റ്",
}
MESSAGES = {
    "en-IN": "I can help with that using the appropriate tool. Open it to provide the details and review the result.",
    "hi-IN": "इसके लिए सही टूल उपलब्ध है। विवरण भरने और परिणाम देखने के लिए इसे खोलें।",
    "gu-IN": "આ માટે યોગ્ય સાધન ઉપલબ્ધ છે. વિગતો દાખલ કરવા અને પરિણામ જોવા તેને ખોલો.",
    "mr-IN": "यासाठी योग्य साधन आहे. तपशील देण्यासाठी आणि निकाल पाहण्यासाठी ते उघडा.",
    "ta-IN": "இதற்கு ஏற்ற கருவி உள்ளது. விவரங்களை உள்ளிட்டு முடிவைக் காண திறக்கவும்.",
    "ml-IN": "ഇതിന് അനുയോജ്യമായ ഉപകരണമുണ്ട്. വിവരങ്ങൾ നൽകി ഫലം കാണാൻ തുറക്കുക.",
}
RISK = {
    "en-IN": ("The text has high-risk indicators.", "The text has caution indicators.", "No matching indicator was found. This does not verify safety."),
    "hi-IN": ("इस संदेश में उच्च जोखिम संकेत हैं।", "इस संदेश में सावधानी के संकेत हैं।", "कोई मिलान नहीं मिला। सुरक्षा की पुष्टि नहीं हुई है।"),
    "gu-IN": ("આ સંદેશમાં ઉચ્ચ જોખમના સંકેતો છે.", "આ સંદેશમાં સાવધાનીના સંકેતો છે.", "સંકેત મળ્યો નથી. સલામતીની ખાતરી નથી."),
    "mr-IN": ("या संदेशात उच्च जोखमीची चिन्हे आहेत.", "या संदेशात सावधगिरीची चिन्हे आहेत.", "जुळणारे चिन्ह आढळले नाही. सुरक्षितता पडताळली नाही."),
    "ta-IN": ("இந்த செய்தியில் அதிக ஆபத்து அறிகுறிகள் உள்ளன.", "இந்த செய்தியில் எச்சரிக்கை அறிகுறிகள் உள்ளன.", "பொருந்தும் அறிகுறி இல்லை. பாதுகாப்பு உறுதிசெய்யப்படவில்லை."),
    "ml-IN": ("ഈ സന്ദേശത്തിൽ ഉയർന്ന അപകട സൂചനകളുണ്ട്.", "ഈ സന്ദേശത്തിൽ ജാഗ്രതാ സൂചനകളുണ്ട്.", "പൊരുത്തമുള്ള സൂചനയില്ല. സുരക്ഷ സ്ഥിരീകരിച്ചിട്ടില്ല."),
}
LIVE_MISSING = {
    "en-IN": "I couldn't verify current information from the official source. Please check the official website directly.",
    "hi-IN": "आधिकारिक स्रोत से वर्तमान जानकारी की पुष्टि नहीं हो सकी। सीधे आधिकारिक वेबसाइट देखें।",
    "gu-IN": "સત્તાવાર સ્ત્રોતથી વર્તમાન માહિતી ચકાસી શકાઈ નથી. સત્તાવાર વેબસાઇટ જુઓ.",
    "mr-IN": "अधिकृत स्त्रोताकडून सध्याची माहिती पडताळता आली नाही. अधिकृत संकेतस्थळ पहा.",
    "ta-IN": "அதிகாரப்பூர்வ ஆதாரத்திலிருந்து தற்போதைய தகவலை சரிபார்க்க முடியவில்லை. அதிகாரப்பூர்வ தளத்தைப் பாருங்கள்.",
    "ml-IN": "ഔദ്യോഗിക സ്രോതസ്സിൽ നിന്ന് നിലവിലെ വിവരം സ്ഥിരീകരിക്കാനായില്ല. ഔദ്യോഗിക വെബ്സൈറ്റ് പരിശോധിക്കുക.",
}


def route_chat(question, language):
    value = unicodedata.normalize("NFKC", question).casefold().strip()
    # Definitions and broad educational questions remain RAG queries.
    if re.match(r"^(?:what is|what are|how does|define|explain what|difference between)\b", value):
        return None
    matches = [tool for tool, pattern in PATTERNS.items() if re.search(pattern, value)]
    if len(matches) != 1:
        return None
    tool = matches[0]
    response = MESSAGES.get(language, MESSAGES["en-IN"])
    tool_input = None
    # Only screen text explicitly provided following a request delimiter.
    if tool == "fraud" and ":" in question:
        candidate = question.split(":", 1)[1].strip()
        if candidate:
            tool_input = candidate
            screened = analyze_fraud(candidate)
            index = {"HIGH_RISK_INDICATORS": 0, "CAUTION": 1, "UNVERIFIED": 2}[screened["risk_level"]]
            response = RISK.get(language, RISK["en-IN"])[index] + "\n\n" + response
    return {"response": response, "sources": [], "mode": "tool_route",
            "tool_action": tool, "tool_input": tool_input}


def asks_for_current(question):
    return bool(re.search(r"\b(?:latest|current|today|updated|as of now|right now)\b|आज|वर्तमान|હાલની|आजची|தற்போதைய|ഇപ്പോഴത്തെ",
                          question.casefold()))
