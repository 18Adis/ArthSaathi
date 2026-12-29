"""Bounded, deterministic risk indicators; no external translation or verification."""
import re
import unicodedata


RULES = (
    ("credential_request", "high", "The message requests sensitive credentials."),
    ("advance_payment", "high", "An upfront payment is requested to release a loan."),
    ("guaranteed_loan", "medium", "The loan offer promises unusually easy approval."),
    ("urgency", "medium", "The message creates pressure to act quickly."),
    ("unsafe_download", "high", "The message requests a potentially unsafe download."),
)

# Terms include common native spellings, English and selected Romanized terms.
# Native-script roots intentionally allow suffixes; this is heuristic, not NLP parsing.
TERM_ROWS = {
    "credential": "otp|one time password|upi pin|pin|password|cvv|ओटीपी|ओ.टी.पी|यूपीआई पिन|यूपीआय पिन|पिन नंबर|पिन क्रमांक|पासवर्ड|सीवीवी|સીવીવી|ઓટીપી|ઓ.ટી.પી|યુપીઆઈ પિન|યુપીઆઇ પિન|યુપી આઈ પિન|પિન નંબર|પાસવર્ડ|ஓடிபி|ஓடிபீ|ஒடிபி|ஒடிபீ|ஓடிபி எண்|யுபிஐ பின்|யூபிஐ பின்|பின் எண்|கடவுச்சொல்|பாஸ்வேர்ட்|சிவிவி|ഒടിപി|ഒ.ടി.പി|ഓടിപി|ഒടിപി നമ്പർ|യുപിഐ പിൻ|പിൻ നമ്പർ|പാസ്‌വേഡ്|പാസ് വേർഡ്|പാസ്വേഡ്|സിവിവി",
    "request": "share|send|provide|tell|give|forward|disclose|reply with|enter|submit|reveal|text|type|भेज|बता|बताइ|बताएं|बताय|साझा|शेयर|दर्ज|डाल|दे दो|दें|दीजिए|प्रदान|फॉरवर्ड|पाठव|सांगा|सांग|शेअर|द्या|टाका|कळवा|नोंदवा|મોકલ|જણાવ|કહો|શેર|આપો|આપશો|દાખલ|ભરો|ફોરવર્ડ|அனுப்ப|பகிர|கொடு|தரவும்|சொல்ல|உள்ளிட|வழங்க|பதிவிட|അയക്ക|അയയ്ക്ക|പങ്കിട|പറയ|പറഞ്ഞ|നൽക|നല്‍ക|കൊടുക്ക|ടൈപ്പ്|രേഖപ്പെടുത്ത|bhej|bhejo|bata|batao|bataye|dijiye|de do|do|moklo|mokal|aapo|pathva|pathav|sanga|daya|anuppu|pagir|anuppunga|ayakku|ayakkuka|parayu",
    "loan": "loan|loans|lending|credit approval|कर्ज|क़र्ज़|क़र्ज|ऋण|लोन|लॉन्|कर्ज़|कर्ज मंजुरी|लोन मंजूर|લોન|કરજ|ઋણ|கடன்|லோன்|வாய്പ|ലോൺ|ലോണ്|karz|karj|rin|kadan|vaypa",
    "approval": "approval|approved|मंजूरी|मंजूर|स्वीकृत|મંજૂર|મંજૂરી|அனுமதி|ஒப்புதல்|அங்கீகாரம்|അംഗീകാരം|അനുമതി",
    "money": "₹|rs|inr|rupees|money|fee|fees|payment|amount|रुपये|रुपए|रुपया|पैसे|रक्कम|राशि|शुल्क|फीस|रु|રૂપિયા|રૂ |પૈસા|રકમ|ફી|கட்டணம்|ரூபாய்|ரூ |பணம்|தொகை|രൂപ|പണം|തുക|ഫീസ്|paise|paisa|rupaye|rupiya|rakham|panam",
    "pay": "pay|deposit|transfer|remit|send money|make payment|भुगतान|पैसे भेज|रुपये भेज|रुपए भेज|राशि जमा|पैसे जमा|जमा कर|फीस भर|शुल्क भर|पे करो|पैसे दो|रक्कम भरा|पैसे भरा|पैसे पाठव|रक्कम जमा|शुल्क द्या|ચૂકવ|ચુકવ|પૈસા મોકલ|રકમ મોકલ|પૈસા જમા|ફી ભરો|જમા કરો|செலுத்த|பணம் அனுப்ப|பணம் கட்ட|கட்டணம் கட்ட|பணம் செலுத்த|പണം അയ|പണം അടയ്ക്ക|അടയ്ക്കുക|തുക അയ|തുക അട|ഫീസ് അട|payment karo|paise bhejo|jama karo|paisa do|paisa moklo|paise bhara|panam anuppu",
    "prior": "upfront|in advance|advance fee|advance payment|before receiving|before disbursement|first pay|pay first|release fee|processing fee first|पहले|अग्रिम|एडवांस|पूर्व भुगतान|कर्ज मिळण्यापूर्वी|आधी|अगोदर|आगाऊ|પૂર્વે|પહેલાં|પહેલા|અગાઉ|અગાઉથી|முன்பணம்|முன்கூட்டியே|முதலில்|பெறுவதற்கு முன்|മുൻകൂർ|ആദ്യം|ലഭിക്കുന്നതിന് മുമ്പ്|ലഭിക്കും മുമ്പ്|pehle|pahle|advance|agad|aadi|munpanam|munkur",
    "release": "release|unlock|activate|disburse|disbursement|receive loan|get loan|जारी|रिलीज|रिहा|अनलॉक|सक्रिय|लोन पाने|लोन लेने|ऋण प्राप्त|मिळव|मिळण्यासाठी|मंजुरीसाठी|लोन मिळ|લોન મેળવ|લોન છોડાવ|લોન રિલીઝ|લોન ચાલુ|મંજૂરી માટે|கடன் பெற|கடன் கிடைக்க|விடுவிக்க|செயல்படுத்த|வாய്പ ലഭിക്ക|ലോൺ ലഭിക്ക|വായ്പ അനുവദിക്ക|റിലീസ്|വിടുവിക്ക|loan milne|loan lene|loan pane|loan ke liye|loan melav|loan kidaikka",
    "guarantee": "guaranteed|guarantee|100%|100 percent|100 प्रतिशत|१००%|गारंटी|गारंटीशुदा|पक्का|निश्चित|हमखास|खात्रीशीर|हमी|गॅरंटी|ખાતરી|ગેરંટી|પક્કી|નિશ્ચિત|உறுதி|உத்தரவாதம்|நிச்சயம்|ഉറപ്പ്|ഉറപ്പായ|ഗ്യാരണ്ടി|തീർച്ച|pakka|guarantee wala|pakkī|khatrishir",
    "no_credit": "no credit check|without credit check|no cibil check|without cibil check|no cibil|without cibil|no credit history required|credit check not required|cibil not required|बिना सिबिल|बिना सीबिल|बिना क्रेडिट चेक|बिना क्रेडिट जांच|सिबिल चेक नहीं|सिबिल की जरूरत नहीं|क्रेडिट जाँच नहीं|cibil check नहीं|सिबिल तपासणी नाही|सिबिल तपासणीशिवाय|क्रेडिट तपासणीशिवाय|सिबिलशिवाय|સિબિલ વગર|સિબિલ ચેક વગર|સિબિલ ચકાસણી વગર|સિબિલની જરૂર નથી|cibil વગર|cibil check વગર|ક્રેડિટ ચેક વગર|சிபில் சோதனை இல்லை|சிபில் தேவையில்லை|சிபில் பார்க்காமல்|சிபில் சரிபார்ப்பு இல்லை|சிபில் இன்றி|கிரெடிட் சோதனை இல்லாமல்|സിബിൽ പരിശോധന ഇല്ല|സിബിൽ ആവശ്യമില്ല|സിബിൽ പരിശോധിക്കാതെ|സിബിൽ ചെക്ക് വേണ്ട|cibil ഇല്ലാതെ|bina cibil|bina credit check|cibil check nahi|cibil ke bina",
    "urgent": "act now|offer expires|immediately|urgent|today only|limited time|last chance|hurry up|तुरंत|तत्काल|अभी ही|अभी करें|आज ही|सिर्फ आज|जल्दी करें|अंतिम मौका|सीमित समय|लगेच|तात्काळ|आत्ताच|आजच|फक्त आज|शेवटची संधी|त्वरा करा|તરત|તાત્કાલિક|હમણાં જ|આજે જ|ફક્ત આજે|છેલ્લી તક|ઝડપ કરો|உடனே|உடனடியாக|இப்போதே|இன்று மட்டும்|கடைசி வாய்ப்பு|விரைந்து|ഉടൻ|ഉടനടി|ഇപ്പോൾ തന്നെ|ഇന്ന് മാത്രം|അവസാന അവസരം|വേഗം|turant|jaldi karo|aaj hi|abhi karo|abhi bhejo|lagech|hamna j|udane|udanadiyaga|ippol thanne",
    "install": "install|download|set up|enable remote access|इंस्टॉल|इनस्टॉल|डाउनलोड|इन्स्टॉल|स्थापित|डाउनलोड करा|ઇન્સ્ટોલ|ઇન્સ્ટૉલ|ડાઉનલોડ|સ્થાપિત|நிறுவ|இன்ஸ்டால்|பதிவிறக்க|டவுன்லோட்|ഇൻസ്റ്റാൾ|ഇന്‍സ്റ്റാള്‍|ഇൻസ്റ്റോൾ|ഡൗൺലോഡ്|ഡൌൺലോഡ്|സ്ഥാപിക്ക|install karo|download karo|install cheyyu",
    "unsafe_target": "apk|remote access|remote control|screen sharing app|screen share app|anydesk|teamviewer|quicksupport|एपीके|ए.पी.के|रिमोट एक्सेस|रिमोट कंट्रोल|स्क्रीन शेयरिंग ऐप|रिमोट ॲक्सेस|એપીકે|રિમોટ એક્સેસ|સ્ક્રીન શેરિંગ એપ|ஏபிகே|ஏபிகே கோப்பு|ரிமோட் ஆக்சஸ்|ஸ்கிரீன் ஷேரிங் ஆப்|എപികെ|എ.പി.കെ|റിമോട്ട് ആക്സസ്|റിമോട്ട് ആക്‌സസ്|സ്ക്രീൻ ഷെയറിംഗ് ആപ്പ്",
}

# Payment requests often attach inflection directly to the currency word.
TERM_ROWS["pay"] += "|paying|रुपये भरा|रुपए भरा|रुपये जमा|रक्कम भर|रुपये पाठवा|രൂപ അടയ്ക്ക|രൂപ അടക്ക|രൂപ അട|രൂപ അയയ്ക്ക|രൂപ അയക്ക"
TERM_ROWS["loan"] += "|വായ്പ"
TERM_ROWS["release"] += "|released|unlocked|activated|disbursed|വായ്പ ലഭിക്ക|വായ്പ അനുവദിക്ക"
# The standalone English 'do' is not a credential request; keep specific 'de do'.
TERM_ROWS["request"] = TERM_ROWS["request"].replace("|do|", "|")


def normalize(value):
    value = unicodedata.normalize("NFKC", value).casefold()
    value = re.sub(r"[\u200b\u200c\u200d\u2060\ufeff]", "", value)
    value = value.replace("’", "'")
    return re.sub(r"[^\S\n]+", " ", value)


def term_pattern(row):
    terms = sorted({normalize(term) for term in row.split("|") if term}, key=len, reverse=True)
    parts = []
    for term in terms:
        expression = re.escape(term)
        if term.isascii() and re.search(r"[a-z0-9]", term):
            # Avoid e.g. matching 'pin' within 'shipping'. ASCII boundaries also
            # recognize English terms directly beside Indic-script words.
            expression = r"(?<![a-z0-9])" + expression + r"(?![a-z0-9])"
        parts.append(expression)
    return re.compile("|".join(parts))


PATTERNS = {name: term_pattern(row) for name, row in TERM_ROWS.items()}
# Recognize standalone PIN spellings, not postal PIN-code words.
PATTERNS["credential"] = re.compile(PATTERNS["credential"].pattern + r"|(?<!\w)(?:पिन|પિન|പിൻ)(?!\w|\s*(?:code|कोड|કોડ))")
# Preserve APK extensions, decimal amounts and periods within links.
CLAUSE_BREAK = re.compile(r"[!?;\n।॥]+|\.(?=\s|$)|[,，]\s*|\b(?:but|however)\b|लेकिन|परंतु|ஆனால்|എന്നാൽ")
NEG_BEFORE = re.compile(r"(?:\b(?:never|do not|don't|dont|not)\b|मत|कभी नहीं|नका|नको|(?<!\S)न\s+|(?<!\S)ન\s+|ક્યારેય નહીં|\b(?:mat|kabhi nahi|nahi)\b).{0,22}$")
NEG_AFTER = re.compile(r"^.{0,15}?(?:मत\s*कर|न\s*कर|नहीं\s*कर|नका|नको|नये|નહીં|ન\s*કર|ના\s*કર|வேண்டாம்|கூடாது|செய்யாத|ாதீர்கள்|க்காதீர்கள்|ரുത്|രുത്|രുതേ|പാടില്ല|വേണ്ട|\bmat\b|\bnahi\s*karo\b)")


def matches(clause, name, positive=False):
    result = []
    for match in PATTERNS[name].finditer(clause):
        if name == "credential" and match.group() == "pin":
            before = clause[max(0, match.start() - 18):match.start()]
            # A postal PIN code is an address field, not a banking credential.
            if re.search(r"\b(?:postal|shipping|delivery)\s+$", before):
                continue
        if positive:
            before = clause[max(0, match.start() - 32):match.start()]
            after = clause[match.end():match.end() + 24]
            if NEG_BEFORE.search(before) or NEG_AFTER.search(after):
                continue
        result.append(match.span())
    return result


def nearby(left, right, distance=85):
    return any(max(0, a[0] - b[1], b[0] - a[1]) <= distance for a in left for b in right)


def classify_clause(clause):
    requests = matches(clause, "request", positive=True)
    credentials = matches(clause, "credential")
    found = set()
    if nearby(requests, credentials, 65):
        found.add("credential_request")

    money = matches(clause, "money")
    pay = matches(clause, "pay", positive=True)
    # A request to send a specific amount can be payment even without the word pay.
    pay += [span for span in requests if nearby([span], money, 30)]
    loan = matches(clause, "loan")
    prior = matches(clause, "prior")
    release = matches(clause, "release")
    if nearby(pay, loan, 100) and nearby(pay, prior + release, 95):
        found.add("advance_payment")

    guarantee = matches(clause, "guarantee", positive=True)
    if nearby(guarantee, loan + matches(clause, "approval"), 55) or matches(clause, "no_credit"):
        found.add("guaranteed_loan")
    if matches(clause, "urgent", positive=True):
        found.add("urgency")
    if nearby(matches(clause, "install", positive=True), matches(clause, "unsafe_target"), 80):
        found.add("unsafe_download")
    return found


def analyze_fraud(message: str):
    found = set()
    for clause in CLAUSE_BREAK.split(normalize(message)):
        found.update(classify_clause(clause))
    indicators = [{"id": rule_id, "severity": severity, "reason": reason}
                  for rule_id, severity, reason in RULES if rule_id in found]
    if any(item["severity"] == "high" for item in indicators):
        level = "HIGH_RISK_INDICATORS"
    elif indicators:
        level = "CAUTION"
    else:
        level = "UNVERIFIED"
    return {
        "risk_level": level,
        "verification_status": "NOT_VERIFIED",
        "screening_mode": "multilingual_rules",
        "supported_languages": ["en-IN", "hi-IN", "gu-IN", "mr-IN", "ta-IN", "ml-IN"],
        "indicators": indicators,
        "recommended_actions": [
            "Never share OTPs, PINs or banking passwords.",
            "Verify the lender through its official website.",
            "Avoid opening suspicious links or downloading unknown apps.",
            "If you have lost money, contact your bank promptly."
        ],
        "reporting": {"helpline": "1930", "website": "https://cybercrime.gov.in/"},
        "disclaimer": "This is an automated multilingual rule-based screening, not a definitive fraud determination. No lender or link has been independently verified. A message without matching indicators may still be unsafe."
    }
