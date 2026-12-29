"""Small local, reviewable concept glossary. It enriches search, never generates an answer."""
import unicodedata

# Exact multiword phrases, rather than broad single words, reduce accidental topic changes.
CONCEPTS = {
    "dormant inoperative inactive bank account": (
        "निष्क्रिय खाता", "निष्क्रिय बैंक खाता", "ખાતું નિષ્ક્રિય", "નિષ્ક્રિય ખાતું", "નિષ્ક્રિય ક્યારે", "निष्क्रिय खाते",
        "செயலற்ற வங்கிக் கணக்கு", "നിഷ്ക്രിയ ബാങ്ക് അക്കൗണ്ട്"),
    "compound interest compounding interest on interest": (
        "चक्रवृद्धि ब्याज", "चक्रवाढ व्याज", "ચક્રવૃદ્ધિ વ્યાજ", "கூட்டு வட்டி", "കൂട്ടുപലിശ"),
    "deposit insurance bank deposits DICGC": (
        "जमा बीमा", "बैंक जमा बीमा", "થાપણ વીમો", "ठेवींना विमा", "ठेवींचा विमा", "வைப்பு காப்பீடு", "നിക്ഷേപ ഇൻഷുറൻസ്"),
    "credit score credit report": (
        "क्रेडिट स्कोर", "ક્રેડિટ સ્કોર", "क्रेडिट स्कोअर", "கிரெடிட் ஸ்கோர்", "ക്രെഡിറ്റ് സ്കോർ"),
    "ATM PIN": ("एटीएम पिन", "એટીએમ પિન", "एटीएम पिन", "ஏடிஎம் பின்", "എടിഎം പിൻ"),
    "UPI payment": ("यूपीआई", "યુપીઆઈ", "यूपीआय", "யுபிஐ", "യുപിഐ"),
    "inflation rising prices purchasing power": ("महँगाई", "महंगाई", "મોંઘવારી", "महागाई", "பணவீக்கம்", "പണപ്പെരുപ്പം"),
}


def enrich_question(question):
    value = unicodedata.normalize("NFKC", question).casefold()
    terms = [term for term, aliases in CONCEPTS.items() if any(alias in value for alias in aliases)]
    return question + "\nFinancial search terms: " + "; ".join(terms) if terms else question
