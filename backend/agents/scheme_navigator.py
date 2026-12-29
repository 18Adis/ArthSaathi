from fastapi import APIRouter
from pydantic import BaseModel, Field, StrictBool

router = APIRouter(
    prefix="/api/v1/schemes",
    tags=["Scheme Navigator"]
)


class UserProfile(BaseModel):

    age: int | None = Field(default=None, ge=0, le=120)

    landholding_farmer_family: StrictBool | None = None

    bank_account: StrictBool | None = None
    any_bank_account: StrictBool | None = None

    bpl: StrictBool | None = None

    indian_citizen: StrictBool | None = None
    unorganised_worker: StrictBool | None = None
    income_at_most_15000: StrictBool | None = None
    covered_epfo_esic_nps: StrictBool | None = None
    pays_income_tax: StrictBool | None = None


SCHEMES = [
    {
        "id": "pmjdy",
        "name": "Pradhan Mantri Jan-Dhan Yojana (PMJDY)",
        "category": "Banking",
        "description": "A basic savings account for people without a bank account.",
        "benefits": "A basic account without a minimum-balance requirement; additional benefits have separate conditions.",
        "official_url": "https://www.pmjdy.gov.in/scheme",
        "application": "Ask a bank branch or Bank Mitra about opening a basic account.",
        "notes": "Bank account opening and identity verification requirements still apply.",
        "reviewed_on": "2026-12-28",
        "rules": [
            {"field": "any_bank_account", "equals": False, "label": "Does not already have a bank account."}
        ],
    },
    {
        "id": "pmsym",
        "name": "Pradhan Mantri Shram Yogi Maan-dhan (PM-SYM)",
        "category": "Pension",
        "description": "A voluntary, contributory pension programme for unorganised workers.",
        "benefits": "Eligible participants receive a pension from age 60 under scheme conditions. Contributions are required.",
        "official_url": "https://maandhan.in/",
        "application": "Check the Maandhan portal or visit a Common Service Centre.",
        "notes": "Verify the contribution amount, enrolment requirements and rules before joining.",
        "reviewed_on": "2026-12-28",
        "rules": [
            {"field": "age", "min": 18, "max": 40, "label": "Age 18 to 40 at joining."},
            {"field": "unorganised_worker", "equals": True, "label": "Works in the unorganised sector."},
            {"field": "income_at_most_15000", "equals": True, "label": "Monthly income is Rs. 15,000 or less."},
            {"field": "covered_epfo_esic_nps", "equals": False, "label": "Not covered by EPFO, ESIC or the applicable government-funded NPS."},
            {"field": "pays_income_tax", "equals": False, "label": "Not an income-tax payer."},
        ],
    },
    {
        "id": "pm_kisan",
        "name": "PM-KISAN",
        "category": "Agriculture",
        "description": "Income support for landholding farmer families.",
        "benefits": "Rs. 6,000 per year in three instalments.",
        "official_url": "https://pmkisan.gov.in/",
        "application": "Use New Farmer Registration on the official portal.",
        "notes": "Exclusion categories and land records must be verified.",
        "rules": [
            {
                "field": "landholding_farmer_family",
                "equals": True,
                "label": "Family owns cultivable land in official records."
            }
        ]
    },
    {
        "id": "pmsby",
        "name": "Pradhan Mantri Suraksha Bima Yojana",
        "category": "Accident Insurance",
        "description": "Annual accident insurance scheme.",
        "benefits": (
            "Rs. 2 lakh for accidental death or total permanent "
            "disability; Rs. 1 lakh for covered partial disability."
        ),
        "premium": "Rs. 20 per year.",
        "official_url": (
            "https://financialservices.gov.in/"
            "pradhan-mantri-suraksha-bima-yojana-pmsby"
        ),
        "application": "Contact a participating bank or post office.",
        "notes": "Enrolment requires consent and premium auto-debit.",
        "rules": [
            {
                "field": "age",
                "min": 18,
                "max": 70,
                "label": "Age between 18 and 70 years."
            },
            {
                "field": "bank_account",
                "equals": True,
                "label": "Has an account with a participating bank or post office."
            }
        ]
    },
    {
        "id": "pmjjby",
        "name": "Pradhan Mantri Jeevan Jyoti Bima Yojana",
        "category": "Life Insurance",
        "description": "Renewable annual life insurance scheme.",
        "benefits": "Rs. 2 lakh life insurance cover.",
        "premium": "Standard annual premium of Rs. 436.",
        "official_url": (
            "https://www.financialservices.gov.in/"
            "pradhan-mantri-jeevan-jyoti-bima-yojana-pmjjby"
        ),
        "application": "Contact a participating bank or post office.",
        "notes": (
            "New enrolment, exact age calculation, waiting periods "
            "and renewal conditions must be verified."
        ),
        "rules": [
            {
                "field": "age",
                "min": 18,
                "max": 50,
                "label": "Age between 18 and 50 for new enrolment."
            },
            {
                "field": "bank_account",
                "equals": True,
                "label": "Has an account with a participating bank or post office."
            }
        ]
    },
    {
        "id": "ignoaps",
        "name": "Indira Gandhi National Old Age Pension Scheme",
        "category": "Senior Citizens",
        "description": "Pension assistance for eligible BPL senior citizens.",
        "benefits": (
            "Central assistance of Rs. 200 monthly for ages 60-79 "
            "and Rs. 500 monthly from age 80. State additions may vary."
        ),
        "official_url": "https://nsap.nic.in/",
        "application": (
            "Contact the local government office or check NSAP on UMANG."
        ),
        "notes": "BPL status and applicable government records must be verified.",
        "rules": [
            {
                "field": "age",
                "min": 60,
                "label": "Age 60 years or above."
            },
            {
                "field": "bpl",
                "equals": True,
                "label": "Belongs to the Below Poverty Line category."
            },
            {
                "field": "indian_citizen",
                "equals": True,
                "label": "Citizen of India."
            }
        ]
    }
]


def public_scheme(scheme):

    result = {
        key: value
        for key, value in scheme.items()
        if key != "rules"
    }

    result["eligibility_criteria"] = [
        rule["label"] for rule in scheme["rules"]
    ]

    result["reviewed_on"] = scheme.get("reviewed_on", "2026-12-26")

    return result


def evaluate_scheme(scheme, profile):

    checks = []

    for rule in scheme["rules"]:

        value = getattr(profile, rule["field"])

        if value is None:
            status = "UNKNOWN"

        else:
            passed = True

            if "equals" in rule:
                passed = passed and value == rule["equals"]

            if "min" in rule:
                passed = passed and value >= rule["min"]

            if "max" in rule:
                passed = passed and value <= rule["max"]

            status = "PASSED" if passed else "FAILED"

        checks.append({
            "criterion": rule["label"],
            "status": status
        })

    if any(check["status"] == "FAILED" for check in checks):
        match_status = "DOES_NOT_MATCH_BASIC_CRITERIA"

    elif any(check["status"] == "UNKNOWN" for check in checks):
        match_status = "NEEDS_INFORMATION"

    else:
        match_status = "MATCHES_BASIC_CRITERIA"

    return {
        **public_scheme(scheme),
        "match_status": match_status,
        "checks": checks
    }


@router.get("")
def list_schemes():

    return {
        "total": len(SCHEMES),
        "schemes": [public_scheme(scheme) for scheme in SCHEMES]
    }


@router.post("/match")
def match_schemes(profile: UserProfile):

    results = [
        evaluate_scheme(scheme, profile)
        for scheme in SCHEMES
    ]

    priority = {
        "MATCHES_BASIC_CRITERIA": 0,
        "NEEDS_INFORMATION": 1,
        "DOES_NOT_MATCH_BASIC_CRITERIA": 2
    }

    results.sort(
        key=lambda item: priority[item["match_status"]]
    )

    return {
        "total_schemes": len(results),
        "basic_matches": sum(
            item["match_status"] == "MATCHES_BASIC_CRITERIA"
            for item in results
        ),
        "needs_information": sum(item["match_status"] == "NEEDS_INFORMATION" for item in results),
        "not_matches": sum(item["match_status"] == "DOES_NOT_MATCH_BASIC_CRITERIA" for item in results),
        "schemes": results,
        "disclaimer": (
            "These results are preliminary screening matches, "
            "not official eligibility confirmation or approval."
        )
    }
