# Arth Saathi account persistence v1
from account_data import optional_user_id, record_quiz_attempt
from sqlalchemy.exc import SQLAlchemyError
from fastapi import Depends
from uuid import UUID
from datetime import datetime, date, timedelta, timezone

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field

router = APIRouter(
    prefix="/api/v1/learning",
    tags=["Daily Learning"]
)


LESSONS = [
    {
        "id": "budget_basics",
        "title": "What is a Budget?",
        "category": "Money Management",
        "duration_minutes": 2,
        "content": (
            "A budget is a plan for managing income and expenses. "
            "It helps you understand where your money goes."
        ),
        "example": (
            "If you earn Rs. 20,000 and spend Rs. 15,000, "
            "your remaining balance is Rs. 5,000."
        ),
        "question": "What is the main purpose of a budget?",
        "options": [
            "To increase spending",
            "To manage income and expenses",
            "To borrow more money",
            "To avoid tracking expenses"
        ],
        "answer_index": 1,
        "explanation": (
            "A budget helps you understand and plan "
            "your income and expenses."
        )
    },
    {
        "id": "simple_interest",
        "title": "Understanding Simple Interest",
        "category": "Banking",
        "duration_minutes": 3,
        "content": (
            "Simple interest is calculated on the original "
            "principal amount."
        ),
        "example": (
            "Rs. 1,000 at 10 percent simple interest per year "
            "earns Rs. 100 in one year."
        ),
        "question": (
            "What is one year of simple interest on "
            "Rs. 2,000 at 10 percent?"
        ),
        "options": [
            "Rs. 100",
            "Rs. 500",
            "Rs. 200",
            "Rs. 2,000"
        ],
        "answer_index": 2,
        "explanation": (
            "Simple interest = Principal x Rate x Time. "
            "2000 x 0.10 x 1 = 200."
        )
    },
    {
        "id": "compound_interest",
        "title": "The Power of Compounding",
        "category": "Savings",
        "duration_minutes": 3,
        "content": (
            "Compound interest is calculated on the principal "
            "and accumulated interest."
        ),
        "example": (
            "With annual compounding at 10 percent, "
            "Rs. 1,000 becomes Rs. 1,100 after one year "
            "and Rs. 1,210 after two years."
        ),
        "question": "What does compound interest include?",
        "options": [
            "Principal and accumulated interest",
            "Only the original principal",
            "Only transaction charges",
            "No interest"
        ],
        "answer_index": 0,
        "explanation": (
            "Compounding adds previously earned interest "
            "to the amount used to calculate future interest."
        )
    },
    {
        "id": "inflation",
        "title": "What is Inflation?",
        "category": "Economics",
        "duration_minutes": 2,
        "content": (
            "Inflation is a general increase in prices over time. "
            "It reduces the purchasing power of money."
        ),
        "example": (
            "If a product costs Rs. 100 today and Rs. 110 later, "
            "its price has increased by 10 percent."
        ),
        "question": (
            "What generally happens to purchasing power "
            "when prices rise and income stays unchanged?"
        ),
        "options": [
            "It increases",
            "It remains unchanged",
            "It doubles",
            "It decreases"
        ],
        "answer_index": 3,
        "explanation": (
            "When prices increase, the same amount of "
            "money generally buys fewer goods and services."
        )
    },
    {
        "id": "needs_wants",
        "title": "Needs vs Wants",
        "category": "Money Management",
        "duration_minutes": 2,
        "content": (
            "Needs are essential expenses, while wants are "
            "optional expenses. Their classification can "
            "depend on individual circumstances."
        ),
        "example": (
            "Basic groceries are generally a need, "
            "while an optional entertainment subscription "
            "is usually a want."
        ),
        "question": "Which is generally an essential expense?",
        "options": [
            "Luxury accessories",
            "Basic groceries",
            "Optional streaming subscription",
            "Designer clothing"
        ],
        "answer_index": 1,
        "explanation": (
            "Basic groceries support everyday nutritional needs."
        )
    },
    {
        "id": "savings_goals",
        "title": "Setting a Savings Goal",
        "category": "Savings",
        "duration_minutes": 2,
        "content": (
            "A savings goal defines an amount you want "
            "to accumulate over a particular period."
        ),
        "example": (
            "A goal of Rs. 12,000 in 12 months requires "
            "Rs. 1,000 per month, ignoring interest."
        ),
        "question": (
            "How much must you save monthly to reach "
            "Rs. 6,000 in six months, ignoring interest?"
        ),
        "options": [
            "Rs. 500",
            "Rs. 6,000",
            "Rs. 1,000",
            "Rs. 100"
        ],
        "answer_index": 2,
        "explanation": (
            "Divide the savings goal by the number of months. "
            "6000 / 6 = 1000."
        )
    },
    {
        "id": "loan_cost",
        "title": "Understanding Loan Repayment",
        "category": "Loans",
        "duration_minutes": 3,
        "content": (
            "The total cost of borrowing can include interest "
            "and applicable fees in addition to the principal."
        ),
        "example": (
            "If you borrow Rs. 10,000 and make total payments "
            "of Rs. 12,000 with no separate fees, "
            "your borrowing cost is Rs. 2,000."
        ),
        "question": (
            "If you borrow Rs. 5,000 and repay Rs. 6,000 "
            "in total, what is the borrowing cost?"
        ),
        "options": [
            "Rs. 1,000",
            "Rs. 5,000",
            "Rs. 6,000",
            "Rs. 0"
        ],
        "answer_index": 0,
        "explanation": (
            "Borrowing cost is total repayment minus "
            "the principal in this simplified example."
        )
    }
]


# Keep existing IDs and add original practical scenarios. The existing account
# progress endpoint sees this catalogue, with no schema migration.
LESSONS.extend([
    {
        "id": "safe_upi",
        "title": "A suspicious payment request",
        "category": "Digital Safety",
        "duration_minutes": 2,
        "content": "A payment request may be unexpected or misleading. Check the recipient, amount and purpose inside your own official payment app.",
        "example": "A stranger says you won a prize and sends a request for Rs. 999.",
        "question": "What should you do before authorising the request?",
        "options": ["Enter the PIN immediately", "Check the recipient, amount and purpose", "Send the PIN to the stranger", "Forward the request to friends"],
        "answer_index": 1,
        "explanation": "Check the transaction in your own app. Never disclose a UPI PIN or authorise a payment just because someone promises a prize.",
        "source_url": "https://www.npci.org.in/what-we-do/upi/faqs",
    },
    {
        "id": "loan_comparison",
        "title": "Compare the full loan cost",
        "category": "Loans",
        "duration_minutes": 3,
        "content": "Monthly payments alone may not reveal the total cost. Compare repayment totals, interest and applicable charges.",
        "example": "Two loans each provide Rs. 10,000. The first requires Rs. 11,000 total and the second Rs. 11,500 total, including all fees.",
        "question": "Which has the lower total borrowing cost in this example?",
        "options": ["The first", "The second", "Both are equal", "There is no way to calculate it"],
        "answer_index": 0,
        "explanation": "With the stated amounts, the borrowing costs are Rs. 1,000 and Rs. 1,500. Other loan terms may also matter.",
        "source_url": "https://www.rbi.org.in/Scripts/NotificationUser.aspx?Id=12663&Mode=",
    },
    {
        "id": "irregular_income",
        "title": "Plan for irregular income",
        "category": "Money Management",
        "duration_minutes": 3,
        "content": "If income changes from month to month, a flexible budget can separate essential expenses from optional expenses.",
        "example": "A worker earns Rs. 18,000 one month and Rs. 12,000 the next. Essential expenses are Rs. 10,000 each month.",
        "question": "What is left after essentials in the lower-income month?",
        "options": ["Rs. 8,000", "Rs. 12,000", "Rs. 2,000", "Rs. 10,000"],
        "answer_index": 2,
        "explanation": "Rs. 12,000 minus Rs. 10,000 equals Rs. 2,000. This is before any other expenses.",
    },
    {
        "id": "unexpected_expense",
        "title": "Prepare for an unexpected expense",
        "category": "Savings",
        "duration_minutes": 2,
        "content": "A separate emergency reserve is money set aside for unexpected essential costs. The amount depends on circumstances.",
        "example": "You have Rs. 5,000 in a reserve and use Rs. 1,800 for an urgent repair.",
        "question": "How much remains in the reserve?",
        "options": ["Rs. 6,800", "Rs. 1,800", "Rs. 5,000", "Rs. 3,200"],
        "answer_index": 3,
        "explanation": "Rs. 5,000 minus Rs. 1,800 leaves Rs. 3,200.",
    },
    {
        "id": "fraud_red_flags",
        "title": "Recognise a risky loan message",
        "category": "Digital Safety",
        "duration_minutes": 2,
        "content": "Unsolicited offers may use pressure, requests for credentials, or unexpected fees. These are risk indicators, not a complete verification test.",
        "example": "A message asks for your OTP to unlock a guaranteed loan.",
        "question": "Which is the most suspicious part of this message?",
        "options": ["The word loan", "The request for an OTP", "The message is short", "The message uses a number"],
        "answer_index": 1,
        "explanation": "An OTP is a sensitive credential. A request to disclose it is a serious warning sign.",
        "source_url": "https://www.rbi.org.in/",
    },
    {
        "id": "verify_scheme",
        "title": "Check a scheme before applying",
        "category": "Government Schemes",
        "duration_minutes": 2,
        "content": "Government schemes have specific eligibility rules. A preliminary match is not a guarantee of approval.",
        "example": "A neighbour says everyone qualifies for a pension scheme. The official criteria include age and occupation.",
        "question": "What is the best way to confirm eligibility?",
        "options": ["Trust a forwarded message", "Assume all applicants qualify", "Check the official scheme criteria and application channel", "Pay someone who promises approval"],
        "answer_index": 2,
        "explanation": "Check the official eligibility conditions and application channel. Screening results alone do not establish approval.",
    },
])


class QuizRequest(BaseModel):

    answer_index: int = Field(
        ge=0,
        le=3,
        strict=True
    )


def public_lesson(lesson):

    return {
        key: value
        for key, value in lesson.items()
        if key not in ["answer_index", "explanation"]
    }


def find_lesson(lesson_id):

    for lesson in LESSONS:
        if lesson["id"] == lesson_id:
            return lesson

    raise HTTPException(
        status_code=404,
        detail="Lesson not found"
    )


@router.get("/today")
def today_lesson():

    ist = timezone(
        timedelta(hours=5, minutes=30)
    )

    today = datetime.now(ist).date()

    start_date = date(2026, 12, 26)

    day_number = (today - start_date).days

    lesson = LESSONS[day_number % len(LESSONS)]

    return {
        "date": today.isoformat(),
        "lesson": public_lesson(lesson)
    }


@router.get("/lessons")
def all_lessons():

    return {
        "total": len(LESSONS),
        "lessons": [
            public_lesson(lesson)
            for lesson in LESSONS
        ]
    }


@router.get("/lessons/{lesson_id}")
def get_lesson(lesson_id: str):

    return public_lesson(
        find_lesson(lesson_id)
    )


@router.post("/lessons/{lesson_id}/quiz")
def evaluate_quiz(
    lesson_id: str,
    payload: QuizRequest,
    user_id: UUID | None = Depends(optional_user_id)
):

    lesson = find_lesson(lesson_id)

    correct = (
        payload.answer_index == lesson["answer_index"]
    )

    try:
        progress_saved = record_quiz_attempt(user_id, lesson_id, correct)
    except SQLAlchemyError:
        progress_saved = False

    return {
        "lesson_id": lesson_id,
        "progress_saved": progress_saved,
        "correct": correct,
        "score": 1 if correct else 0,
        "correct_answer": lesson["options"][
            lesson["answer_index"]
        ],
        "explanation": lesson["explanation"]
    }
